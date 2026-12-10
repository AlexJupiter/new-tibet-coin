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
        uint16 releasedBps; // Cumulative share available once transfers open. 10,000 = 100%.
    }

    mapping(address => Grant) public grants;

    error InvalidGrant();
    error InvalidRelease();
    error LockedBalance();
    error InvalidFoundationSafe();
    error Unauthorized(address caller);
    error TransfersAlreadyEnabled();
    error TransfersDisabled();

    event TransfersEnabled();
    event GrantDistributed(address indexed holder, uint128 amount, uint16 releasedBps);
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

    /// @notice Open transfers permanently, applying each grant's initial percentage.
    function enableTransfers() external onlyFoundation {
        if (transfersEnabled) revert TransfersAlreadyEnabled();

        transfersEnabled = true;
        emit TransfersEnabled();
    }

    /// @notice Deliver the grant and record its initial release percentage in one call.
    function distributeLocked(address holder, uint128 amount, uint16 releasedBps)
        external
        onlyFoundation
    {
        if (
            holder == address(0) || holder == foundationSafe || holder == address(this)
                || amount == 0 || releasedBps > 10_000 || lockedBalanceOf(holder) != 0
        ) revert InvalidGrant();
        _transfer(foundationSafe, holder, amount);
        grants[holder] = Grant(amount, releasedBps);
        emit GrantDistributed(holder, amount, releasedBps);
    }

    /// @notice Increase the cumulative share of this holder's original grant, in basis points.
    function setReleasedBps(address holder, uint16 releasedBps) external onlyFoundation {
        if (!transfersEnabled) revert TransfersDisabled();
        Grant storage grant = grants[holder];
        if (grant.amount == 0 || releasedBps <= grant.releasedBps || releasedBps > 10_000) {
            revert InvalidRelease();
        }
        grant.releasedBps = releasedBps;
        emit ReleaseUpdated(holder, releasedBps);
    }

    function lockedBalanceOf(address holder) public view returns (uint256) {
        Grant memory grant = grants[holder];
        uint256 amount = grant.amount;
        if (amount == 0 || !transfersEnabled) return amount;
        return amount - amount * grant.releasedBps / 10_000;
    }

    function spendableBalanceOf(address holder) external view returns (uint256) {
        if (!transfersEnabled && holder != foundationSafe) return 0;
        return balanceOf(holder) - lockedBalanceOf(holder);
    }

    /// @dev Only the Safe may distribute before listing. Every holder debit must preserve its floor.
    function _update(address from, address to, uint256 value) internal override(ERC20, ERC20Votes) {
        if (!transfersEnabled && from != address(0) && from != foundationSafe) {
            revert TransfersDisabled();
        }
        super._update(from, to, value);
        uint256 floor = lockedBalanceOf(from);
        if (floor != 0 && balanceOf(from) < floor) revert LockedBalance();
    }

    function nonces(address owner) public view override(ERC20Permit, Nonces) returns (uint256) {
        return super.nonces(owner);
    }
}
