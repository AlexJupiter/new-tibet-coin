// SPDX-License-Identifier: MIT
pragma solidity 0.8.37;

import { ERC20 } from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import { ERC20Burnable } from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import { ERC20Permit } from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Permit.sol";
import { ERC20Votes } from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Votes.sol";
import { Nonces } from "@openzeppelin/contracts/utils/Nonces.sol";

/// @title New Tibet Coin
/// @notice Direct-wallet grants with instalments released round-wide by the Foundation Safe.
contract NewTibetCoin is ERC20, ERC20Burnable, ERC20Permit, ERC20Votes {
    uint256 public constant INITIAL_SUPPLY = 13_000_000_000 ether;

    address public immutable foundationSafe;

    struct Round {
        uint16 totalInstalments;
        uint16 releasedInstalments;
    }

    struct Allocation {
        uint32 roundId;
        uint224 originalAmount;
    }

    uint256 public transfersEnabledAt;
    uint32 public roundCount;
    mapping(uint32 => Round) public rounds;
    mapping(address => Allocation) public allocations;

    error InvalidFoundationSafe();
    error Unauthorized(address caller);
    error TransfersAlreadyEnabled();
    error TransfersDisabled();

    error InvalidRound();
    error InvalidInstalment();
    error InvalidAllocation();
    error LockedBalance();

    event TransfersEnabled();
    event RoundAdded(uint32 indexed roundId, uint16 totalInstalments);
    event AllocationDistributed(address indexed holder, uint32 indexed roundId, uint256 amount);
    event InstalmentReleased(uint32 indexed roundId, uint16 previous, uint16 released);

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
        _addRound(4); // 1: early investors
        _addRound(8); // 2: founding team
        _mint(foundationSafe_, INITIAL_SUPPLY);
    }

    function transfersEnabled() public view returns (bool) {
        return transfersEnabledAt != 0;
    }

    /// @notice Open listing and release the first investor instalment atomically.
    function enableTransfers() external onlyFoundation {
        if (transfersEnabled()) revert TransfersAlreadyEnabled();
        transfersEnabledAt = block.timestamp;
        emit TransfersEnabled();
        releaseInstalment(1, 1);
    }

    function addRound(uint16 totalInstalments) external onlyFoundation returns (uint32) {
        return _addRound(totalInstalments);
    }

    function _addRound(uint16 totalInstalments) private returns (uint32 id) {
        if (totalInstalments == 0) revert InvalidInstalment();
        id = ++roundCount;
        rounds[id].totalInstalments = totalInstalments;
        emit RoundAdded(id, totalInstalments);
    }

    /// @notice Advance exactly one instalment. The Safe checks the due date before signing.
    function releaseInstalment(uint32 roundId, uint16 targetInstalment) public onlyFoundation {
        if (!transfersEnabled()) revert TransfersDisabled();
        Round storage round = rounds[roundId];
        uint16 previous = round.releasedInstalments;
        if (targetInstalment > round.totalInstalments || targetInstalment != uint256(previous) + 1)
        {
            revert InvalidInstalment();
        }
        round.releasedInstalments = targetInstalment;
        emit InstalmentReleased(roundId, previous, targetInstalment);
    }

    function distributeLocked(address recipient, uint256 amount, uint32 roundId)
        external
        onlyFoundation
    {
        if (rounds[roundId].totalInstalments == 0) revert InvalidRound();
        if (
            recipient == address(0) || recipient == address(this) || recipient == foundationSafe
                || amount == 0 || lockedBalanceOf(recipient) != 0
        ) revert InvalidAllocation();
        _transfer(foundationSafe, recipient, amount);
        // A successful transfer cannot exceed the fixed supply, which fits in uint224.
        allocations[recipient] = Allocation(roundId, uint224(amount));
        emit AllocationDistributed(recipient, roundId, amount);
    }

    function lockedBalanceOf(address holder) public view returns (uint256) {
        Allocation storage grant = allocations[holder];
        uint256 amount = grant.originalAmount;
        if (amount == 0) return 0;
        Round memory round = rounds[grant.roundId];
        return amount - amount * round.releasedInstalments / round.totalInstalments;
    }

    function spendableBalanceOf(address holder) external view returns (uint256) {
        if (!transfersEnabled() && holder != foundationSafe) return 0;
        return balanceOf(holder) - lockedBalanceOf(holder);
    }

    function _update(address from, address to, uint256 value) internal override(ERC20, ERC20Votes) {
        if (from == address(0) || from == foundationSafe) return super._update(from, to, value);
        if (!transfersEnabled()) revert TransfersDisabled();
        super._update(from, to, value);
        uint256 floor = lockedBalanceOf(from);
        if (floor != 0 && balanceOf(from) < floor) revert LockedBalance();
    }

    function nonces(address owner) public view override(ERC20Permit, Nonces) returns (uint256) {
        return super.nonces(owner);
    }
}
