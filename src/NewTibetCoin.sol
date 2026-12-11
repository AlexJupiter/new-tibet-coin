// SPDX-License-Identifier: MIT
pragma solidity 0.8.37;

import { ERC20 } from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import { ERC20Burnable } from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import { ERC20Permit } from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Permit.sol";
import { ERC20Votes } from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Votes.sol";
import { Nonces } from "@openzeppelin/contracts/utils/Nonces.sol";

/// @title New Tibet Coin
/// @notice Fixed-supply token with global activation and scheduled direct-wallet allocations.
contract NewTibetCoin is ERC20, ERC20Burnable, ERC20Permit, ERC20Votes {
    uint256 public constant INITIAL_SUPPLY = 13_000_000_000 ether;

    struct Schedule {
        uint32 firstDelaySeconds;
        uint32 intervalSeconds;
        uint16 instalments;
    }

    struct Allocation {
        uint32 scheduleId;
        uint256 originalAmount;
    }

    address public immutable foundationSafe;
    uint256 public transfersEnabledAt;
    uint32 public scheduleCount;
    mapping(uint32 => Schedule) public schedules;
    mapping(address => Allocation) public allocations;

    error InvalidFoundationSafe();
    error Unauthorized(address caller);
    error TransfersAlreadyEnabled();
    error TransfersDisabled();
    error InvalidSchedule();
    error InvalidAmount();
    error InvalidRecipient();
    error ActiveAllocation();
    error LockedBalance();

    event TransfersEnabled();
    event ScheduleAdded(
        uint32 indexed scheduleId,
        uint32 firstDelaySeconds,
        uint32 intervalSeconds,
        uint16 instalments
    );
    event AllocationDistributed(address indexed holder, uint32 indexed scheduleId, uint256 amount);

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
        _addSchedule(0, 90 days, 4);
        _addSchedule(365 days, 90 days, 8);
        _mint(foundationSafe_, INITIAL_SUPPLY);
    }

    function transfersEnabled() public view returns (bool) {
        return transfersEnabledAt != 0;
    }

    /// @notice Start all schedules at this block and permanently enable general transfers.
    function enableTransfers() external onlyFoundation {
        if (transfersEnabled()) revert TransfersAlreadyEnabled();
        transfersEnabledAt = block.timestamp;
        emit TransfersEnabled();
    }

    /// @notice Enter whole or fractional days from activation. Durations round to the nearest second.
    function addSchedule(
        string calldata daysAfterActivation,
        string calldata daysBetweenReleases,
        uint16 instalments
    ) external onlyFoundation returns (uint32) {
        return _addSchedule(
            _secondsFromDays(daysAfterActivation),
            _secondsFromDays(daysBetweenReleases),
            instalments
        );
    }

    function _secondsFromDays(string calldata input) private pure returns (uint32) {
        bytes calldata text = bytes(input);
        require(text.length != 0 && text.length <= 24, InvalidSchedule());
        uint256 digits = 0;
        uint256 scale = 0; // After the point, multiply by ten for each fractional digit.
        for (uint256 i; i < text.length; ++i) {
            bytes1 c = text[i];
            if (c == ".") {
                require(scale == 0 && i != 0 && i + 1 < text.length, InvalidSchedule());
                scale = 1;
            } else {
                require(c >= "0" && c <= "9", InvalidSchedule());
                digits = digits * 10 + (uint8(c) - uint8(bytes1("0")));
                scale *= 10;
            }
        }
        require(scale <= 1e18, InvalidSchedule());
        if (scale == 0) scale = 1;
        uint256 duration = (digits * 1 days + scale / 2) / scale;
        require(duration <= type(uint32).max && (duration != 0 || digits == 0), InvalidSchedule());
        return uint32(duration);
    }

    function _addSchedule(uint32 firstDelay, uint32 interval, uint16 count)
        private
        returns (uint32 id)
    {
        if (interval == 0 || count == 0) revert InvalidSchedule();
        id = ++scheduleCount;
        schedules[id] = Schedule(firstDelay, interval, count);
        emit ScheduleAdded(id, firstDelay, interval, count);
    }

    function distributeLocked(address recipient, uint256 amount, uint32 scheduleId)
        external
        onlyFoundation
    {
        if (schedules[scheduleId].instalments == 0) revert InvalidSchedule();
        if (amount == 0) revert InvalidAmount();
        if (recipient == address(0) || recipient == foundationSafe || recipient == address(this)) {
            revert InvalidRecipient();
        }
        if (lockedBalanceOf(recipient) != 0) revert ActiveAllocation();
        allocations[recipient] = Allocation(scheduleId, amount);
        _transfer(foundationSafe, recipient, amount);
        emit AllocationDistributed(recipient, scheduleId, amount);
    }

    /// @notice Remaining scheduled principal, excluding any independent balance.
    function lockedBalanceOf(address holder) public view returns (uint256) {
        Allocation storage allocation = allocations[holder];
        uint256 amount = allocation.originalAmount;
        if (amount == 0 || !transfersEnabled()) return amount;
        Schedule memory terms = schedules[allocation.scheduleId];
        uint256 first = transfersEnabledAt + terms.firstDelaySeconds;
        if (block.timestamp < first) return amount;
        uint256 due = 1 + (block.timestamp - first) / terms.intervalSeconds;
        // The fixed supply times any uint16 instalment count fits in uint256.
        return due >= terms.instalments ? 0 : amount - amount * due / terms.instalments;
    }

    /// @notice Maximum ordinary spend now, including the global pre-listing restriction.
    function spendableBalanceOf(address holder) public view returns (uint256) {
        if (!transfersEnabled() && holder != foundationSafe) return 0;
        return balanceOf(holder) - lockedBalanceOf(holder);
    }

    /// @dev Every holder debit, including a burn or allowance spend, must preserve the lock.
    function _update(address from, address to, uint256 value) internal override(ERC20, ERC20Votes) {
        if (from == address(0) || from == foundationSafe) return super._update(from, to, value);
        if (!transfersEnabled()) revert TransfersDisabled();
        super._update(from, to, value);
        uint256 locked = lockedBalanceOf(from);
        if (locked != 0 && balanceOf(from) < locked) revert LockedBalance();
    }

    function nonces(address owner) public view override(ERC20Permit, Nonces) returns (uint256) {
        return super.nonces(owner);
    }
}
