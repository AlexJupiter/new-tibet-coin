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
    uint64 private _lastMoveRequestId; // Never reset on cancellation, release or wallet reuse.

    struct MoveRequest {
        address to;
        uint64 requestId;
    }

    struct Grant {
        uint128 amount;
        uint16 releasedBps; // Cumulative share released by the Safe. 10,000 = 100%.
        uint64 grantId; // Zero means no grant. A move preserves the ID.
    }

    mapping(address => Grant) public grants;
    mapping(address => MoveRequest) public pendingGrantMove;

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
        address indexed holder, address indexed to, uint256 amount, uint64 indexed requestId
    );
    event PendingGrantMoveCleared(address indexed holder, address indexed to);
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

    /// @notice Deliver a fully frozen grant from the Safe.
    function distributeLocked(address holder, uint128 amount) external onlyFoundation {
        _checkGrant(holder, amount);
        _transfer(foundationSafe, holder, amount);
        uint64 grantId = ++_lastGrantId;
        grants[holder] = Grant(amount, 0, grantId);
        emit GrantDistributed(holder, grantId, amount);
    }

    /// @notice Request or replace a move of your entire lock without granting spending rights.
    function requestGrantMove(address to) external {
        address holder = _msgSender();
        uint256 locked = lockedBalanceOf(holder);
        _checkGrant(to, locked);
        _clearGrantMove(holder);
        uint64 requestId = ++_lastMoveRequestId;
        pendingGrantMove[holder] = MoveRequest(to, requestId);
        emit GrantMoveRequested(holder, to, locked, requestId);
    }

    /// @notice Withdraw your pending request before the Safe executes it.
    function cancelGrantMove() external {
        address holder = _msgSender();
        require(pendingGrantMove[holder].to != address(0), InvalidMoveRequest());
        _clearGrantMove(holder);
    }

    function _clearGrantMove(address holder) private {
        address to = pendingGrantMove[holder].to;
        if (to != address(0)) {
            delete pendingGrantMove[holder];
            emit PendingGrantMoveCleared(holder, to);
        }
    }

    /// @notice Accept the holder's chosen destination and preserve the original release basis.
    /// @param grantId ID of the source grant approved by the Safe, preserved across the move.
    /// @param expectedLockedAmount Entire remaining lock in base units, as reviewed by the Safe.
    /// @param requestId The specific holder request reviewed by the Safe, even for identical moves.
    function moveLockedGrant(
        address from,
        address to,
        uint64 grantId,
        uint256 expectedLockedAmount,
        uint64 requestId
    ) external onlyFoundation {
        uint256 locked = lockedBalanceOf(from);
        _checkGrant(to, locked);
        require(grantId != 0 && grants[from].grantId == grantId, InvalidGrant());
        require(locked == expectedLockedAmount, InvalidGrant());
        MoveRequest memory request = pendingGrantMove[from];
        require(request.to == to && request.requestId == requestId, InvalidMoveRequest());

        _clearGrantMove(from);
        grants[to] = grants[from];
        delete grants[from];
        // Move the lock even before listing, keeping ERC20 balances and votes in sync.
        super._update(from, to, locked);
        emit LockedGrantMoved(from, to, grantId, locked);
    }

    /// @notice Return the caller's entire locked remainder to the Foundation Safe for reuse.
    /// @param grantId ID of the caller's grant, to protect a later grant of the same size.
    /// @param expectedAmount Exact locked balance in base units. Partial returns are invalid.
    function returnLockedGrant(uint64 grantId, uint256 expectedAmount) external {
        address holder = _msgSender();
        uint256 locked = lockedBalanceOf(holder);
        require(locked != 0 && locked == expectedAmount, InvalidGrant());
        require(grantId != 0 && grants[holder].grantId == grantId, InvalidGrant());
        _clearGrantMove(holder);
        delete grants[holder];
        // Like a grant move, this works before listing. The Safe receives no lock.
        super._update(holder, foundationSafe, locked);
        emit LockedGrantReturned(holder, grantId, locked);
    }

    function _checkGrant(address holder, uint256 amount) private view {
        bool reserved = holder == foundationSafe || holder == address(this) || holder == address(0);
        require(!reserved && amount != 0 && lockedBalanceOf(holder) == 0, InvalidGrant());
    }

    /// @notice Increase the cumulative share of this holder's original grant, in basis points.
    /// @dev Bind queued Safe instructions to the original grant, even when a wallet is reused.
    function setReleasedBps(address holder, uint64 grantId, uint16 releasedBps)
        external
        onlyFoundation
    {
        if (!transfersEnabled) revert TransfersDisabled();
        Grant storage grant = grants[holder];
        require(grantId != 0 && grant.grantId == grantId, InvalidRelease());
        require(releasedBps > grant.releasedBps && releasedBps <= 10_000, InvalidRelease());
        // Invalidate consent even if rounding leaves the locked amount unchanged.
        _clearGrantMove(holder);
        grant.releasedBps = releasedBps;
        emit ReleaseUpdated(holder, grantId, releasedBps);
    }

    function lockedBalanceOf(address holder) public view returns (uint256) {
        Grant storage grant = grants[holder];
        uint256 amount = grant.amount;
        return amount == 0 ? 0 : amount - amount * grant.releasedBps / 10_000;
    }

    function spendableBalanceOf(address holder) external view returns (uint256) {
        if (!transfersEnabled && holder != foundationSafe) return 0;
        return balanceOf(holder) - lockedBalanceOf(holder);
    }

    /// @dev Ordinary transfers and burns must respect both the listing gate and the grant floor.
    function _update(address from, address to, uint256 value) internal override(ERC20, ERC20Votes) {
        if (!transfersEnabled) {
            require(from == address(0) || from == foundationSafe, TransfersDisabled());
        }
        super._update(from, to, value);
        uint256 floor = lockedBalanceOf(from);
        require(floor == 0 || balanceOf(from) >= floor, LockedBalance());
    }

    function nonces(address owner) public view override(ERC20Permit, Nonces) returns (uint256) {
        return super.nonces(owner);
    }
}
