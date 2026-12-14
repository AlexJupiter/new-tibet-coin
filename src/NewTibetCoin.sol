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

    struct Grant {
        uint128 amount;
        uint16 releasedBps; // Cumulative share released by the Safe. 10,000 = 100%.
    }

    mapping(address => Grant) public grants;

    error InvalidGrant();
    error InvalidRelease();
    error InvalidMoveApproval();
    error LockedBalance();
    error InvalidFoundationSafe();
    error Unauthorized(address caller);
    error TransfersAlreadyEnabled();
    error TransfersDisabled();

    event TransfersEnabled();
    event GrantDistributed(address indexed holder, uint128 amount);
    event LockedGrantMoved(address indexed from, address indexed to, uint256 amount);
    event LockedGrantReturned(address indexed holder, uint256 amount);
    event ReleaseUpdated(address indexed holder, uint16 releasedBps);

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
        grants[holder] = Grant(amount, 0);
        emit GrantDistributed(holder, amount);
    }

    /// @notice Move the entire locked remainder with an exact allowance to the Safe.
    /// @dev The holder trusts the Safe to choose the destination. The release basis stays intact.
    function moveLockedGrant(address from, address to) external onlyFoundation {
        uint256 locked = lockedBalanceOf(from);
        _checkGrant(to, locked);
        require(allowance(from, foundationSafe) == locked, InvalidMoveApproval());

        _approve(from, foundationSafe, 0);
        grants[to] = grants[from];
        delete grants[from];
        // Move the lock even before listing, keeping ERC20 balances and votes in sync.
        super._update(from, to, locked);
        emit LockedGrantMoved(from, to, locked);
    }

    /// @notice Return the caller's entire locked remainder to the Foundation Safe for reuse.
    function returnLockedGrant() external {
        address holder = _msgSender();
        uint256 locked = lockedBalanceOf(holder);
        require(locked != 0, InvalidGrant());

        delete grants[holder];
        // Like a grant move, this works before listing. The Safe receives no lock.
        super._update(holder, foundationSafe, locked);
        emit LockedGrantReturned(holder, locked);
    }

    function _checkGrant(address holder, uint256 amount) private view {
        bool reserved = holder == foundationSafe || holder == address(this) || holder == address(0);
        require(!reserved && amount != 0 && lockedBalanceOf(holder) == 0, InvalidGrant());
    }

    /// @notice Increase the cumulative share of this holder's original grant, in basis points.
    function setReleasedBps(address holder, uint16 releasedBps) external onlyFoundation {
        if (!transfersEnabled) revert TransfersDisabled();
        Grant storage grant = grants[holder];
        require(grant.amount != 0, InvalidRelease());
        require(releasedBps > grant.releasedBps && releasedBps <= 10_000, InvalidRelease());
        grant.releasedBps = releasedBps;
        emit ReleaseUpdated(holder, releasedBps);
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
