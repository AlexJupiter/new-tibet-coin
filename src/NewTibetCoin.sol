// SPDX-License-Identifier: MIT
pragma solidity 0.8.37;

import { ERC20 } from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import { ERC20Burnable } from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import { ERC20Permit } from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Permit.sol";
import { ERC20Votes } from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Votes.sol";
import { Nonces } from "@openzeppelin/contracts/utils/Nonces.sol";

/// @title New Tibet Coin
/// @notice Fixed-supply token with a one-way Foundation-controlled transfer release.
contract NewTibetCoin is ERC20, ERC20Burnable, ERC20Permit, ERC20Votes {
    uint256 public constant INITIAL_SUPPLY = 13_000_000_000 ether;

    address public immutable foundationSafe;
    bool public transfersEnabled;
    uint64 private _lastGrantId;

    struct Grant {
        uint128 amount;
        uint16 releasedBps; // Cumulative share released by the Safe. 10,000 = 100%.
        address holder; // Only this address can request a move or return the remaining lock.
    }

    // Grant IDs are never reused. Discover them through GrantDistributed and LockedGrantMoved.
    mapping(uint64 => Grant) public grants;
    mapping(uint64 => address) public pendingGrantMove;

    /// @notice Sum of the individually rounded locks held by this address.
    mapping(address => uint256) public lockedBalanceOf;

    error InvalidGrant();
    error InvalidRelease();
    error InvalidMoveRequest();
    error LockedBalance();
    error InvalidFoundationSafe();
    error Unauthorized(address caller);
    error TransfersAlreadyEnabled();
    error TransfersDisabled();

    event TransfersEnabled();
    event GrantDistributed(address indexed holder, uint64 indexed grantId, uint128 amount);
    event GrantMoveRequested(
        address indexed holder, address indexed to, uint64 indexed grantId, uint256 amount
    );
    event PendingGrantMoveCleared(
        address indexed holder, address indexed to, uint64 indexed grantId
    );
    event LockedGrantMoved(
        address indexed from, address indexed to, uint64 indexed grantId, uint256 amount
    );
    event LockedGrantReturned(address indexed holder, uint64 indexed grantId, uint256 amount);
    event ReleaseUpdated(address indexed holder, uint64 indexed grantId, uint16 releasedBps);

    modifier onlyFoundation() {
        if (_msgSender() != foundationSafe) revert Unauthorized(_msgSender());
        _;
    }

    constructor(address foundationSafe_)
        ERC20("New Tibet Coin", "TIBET")
        ERC20Permit("New Tibet Coin")
    {
        if (foundationSafe_ == address(0) || foundationSafe_.code.length == 0) {
            revert InvalidFoundationSafe();
        }

        foundationSafe = foundationSafe_;
        _mint(foundationSafe_, INITIAL_SUPPLY);
    }

    /// @notice Permanently opens general transfers.
    function enableTransfers() external onlyFoundation {
        if (transfersEnabled) revert TransfersAlreadyEnabled();

        transfersEnabled = true;
        emit TransfersEnabled();
    }

    /// @notice Create an independent grant, even if this holder already has locked tokens.
    function distributeLocked(address holder, uint128 amount) external onlyFoundation {
        _checkGrant(holder, amount);
        _transfer(foundationSafe, holder, amount);
        uint64 grantId = ++_lastGrantId;
        grants[grantId] = Grant(amount, 0, holder);
        lockedBalanceOf[holder] += amount;
        emit GrantDistributed(holder, grantId, amount);
    }

    /// @notice Remaining lock for one ID. Zero for unknown, returned or fully released grants.
    function lockedGrantAmount(uint64 grantId) public view returns (uint256) {
        Grant storage grant = grants[grantId];
        uint256 amount = grant.amount;
        return amount - amount * grant.releasedBps / 10_000;
    }

    /// @notice Request or replace the destination for this grant alone.
    function requestGrantMove(uint64 grantId, address to) external {
        address holder = _msgSender();
        uint256 locked = lockedGrantAmount(grantId);
        require(grants[grantId].holder == holder && to != holder, InvalidGrant());
        _checkGrant(to, locked);
        pendingGrantMove[grantId] = to;
        emit GrantMoveRequested(holder, to, grantId, locked);
    }

    function cancelGrantMove(uint64 grantId) external {
        address holder = _msgSender();
        require(
            grants[grantId].holder == holder && pendingGrantMove[grantId] != address(0),
            InvalidMoveRequest()
        );
        _clearGrantMove(grantId, holder);
    }

    function _clearGrantMove(uint64 grantId, address holder) private {
        address to = pendingGrantMove[grantId];
        if (to == address(0)) return;
        delete pendingGrantMove[grantId];
        emit PendingGrantMoveCleared(holder, to, grantId);
    }

    /// @notice Move exactly one grant's remaining lock. Its ID, basis and progress stay intact.
    function moveLockedGrant(address from, address to, uint64 grantId) external onlyFoundation {
        Grant storage grant = grants[grantId];
        uint256 locked = lockedGrantAmount(grantId);
        require(grant.holder == from && from != to, InvalidGrant());
        _checkGrant(to, locked);
        require(pendingGrantMove[grantId] == to, InvalidMoveRequest());

        _clearGrantMove(grantId, from);
        grant.holder = to;
        lockedBalanceOf[from] -= locked;
        lockedBalanceOf[to] += locked;
        // Only this locked amount bypasses the listing gate. Votes follow the balances.
        super._update(from, to, locked);
        emit LockedGrantMoved(from, to, grantId, locked);
    }

    /// @notice Return one entire remaining lock to the Safe, preserving all other grants.
    function returnLockedGrant(uint64 grantId, uint256 expectedAmount) external {
        address holder = _msgSender();
        uint256 locked = lockedGrantAmount(grantId);
        require(
            grants[grantId].holder == holder && locked != 0 && locked == expectedAmount,
            InvalidGrant()
        );

        _clearGrantMove(grantId, holder);
        delete grants[grantId];
        lockedBalanceOf[holder] -= locked;
        super._update(holder, foundationSafe, locked);
        emit LockedGrantReturned(holder, grantId, locked);
    }

    function _checkGrant(address holder, uint256 amount) private view {
        bool reserved = holder == foundationSafe || holder == address(this) || holder == address(0);
        require(!reserved && amount != 0, InvalidGrant());
    }

    /// @notice Increase one grant's cumulative release and retire its record at 100%.
    function setReleasedBps(address holder, uint64 grantId, uint16 releasedBps)
        external
        onlyFoundation
    {
        if (!transfersEnabled) revert TransfersDisabled();
        Grant storage grant = grants[grantId];
        require(grant.amount != 0 && grant.holder == holder, InvalidRelease());
        require(releasedBps > grant.releasedBps && releasedBps <= 10_000, InvalidRelease());

        // Round cumulative values independently per ID. Even a rounding tie clears its request.
        _clearGrantMove(grantId, holder);
        uint256 previous = lockedGrantAmount(grantId);
        grant.releasedBps = releasedBps;
        lockedBalanceOf[holder] -= previous - lockedGrantAmount(grantId);
        if (releasedBps == 10_000) delete grants[grantId];
        emit ReleaseUpdated(holder, grantId, releasedBps);
    }

    function spendableBalanceOf(address holder) external view returns (uint256) {
        if (!transfersEnabled && holder != foundationSafe) return 0;
        return balanceOf(holder) - lockedBalanceOf[holder];
    }

    /// @dev Ordinary transfers and burns must respect both the listing gate and the grant floor.
    function _update(address from, address to, uint256 value) internal override(ERC20, ERC20Votes) {
        if (!transfersEnabled) {
            require(from == address(0) || from == foundationSafe, TransfersDisabled());
        }
        super._update(from, to, value);
        uint256 floor = lockedBalanceOf[from];
        require(floor == 0 || balanceOf(from) >= floor, LockedBalance());
    }

    function nonces(address owner) public view override(ERC20Permit, Nonces) returns (uint256) {
        return super.nonces(owner);
    }
}
