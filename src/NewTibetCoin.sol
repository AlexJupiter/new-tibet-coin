// SPDX-License-Identifier: MIT
pragma solidity 0.8.37;

import { ERC20 } from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import { ERC20Burnable } from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import { ERC20Permit } from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Permit.sol";
import { ERC20Votes } from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Votes.sol";
import { Nonces } from "@openzeppelin/contracts/utils/Nonces.sol";
import { UtcCalendar } from "./UtcCalendar.sol";

/// @title New Tibet Coin
/// @notice Fixed-supply token with global activation and quarterly direct-wallet allocations.
contract NewTibetCoin is ERC20, ERC20Burnable, ERC20Permit, ERC20Votes {
    uint256 public constant INITIAL_SUPPLY = 13_000_000_000 ether;

    struct Schedule {
        uint16 firstUnlockMonths;
        uint16 instalments;
    }

    struct Allocation {
        uint32 scheduleId;
        uint256 originalAmount;
    }

    struct CustodyRequest {
        address destination;
        uint96 nonce;
    }

    address public immutable foundationSafe;
    uint256 public transfersEnabledAt;
    uint32 public scheduleCount;
    mapping(uint32 => Schedule) public schedules;
    mapping(address => Allocation) public allocations;
    mapping(address => CustodyRequest) public custodyRequests;

    error InvalidFoundationSafe();
    error Unauthorized(address caller);
    error TransfersAlreadyEnabled();
    error TransfersDisabled();
    error InvalidSchedule();
    error InvalidAmount();
    error InvalidRecipient();
    error ActiveAllocation();
    error NoLockedAllocation();
    error LockedBalance();
    error PendingRequest();
    error InvalidRequest();

    event TransfersEnabled();
    event ScheduleAdded(uint32 indexed scheduleId, uint16 firstUnlockMonths, uint16 instalments);
    event AllocationDistributed(address indexed holder, uint32 indexed scheduleId, uint256 amount);
    event CustodyMoveRequested(address indexed source, address indexed destination, uint96 nonce);
    event CustodyMoveCancelled(address indexed source, uint96 nonce);
    event CustodyMoveDeclined(address indexed source, uint96 nonce);
    event CustodyMoved(
        address indexed source, address indexed destination, uint96 nonce, uint256 amount
    );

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
        _addSchedule(0, 4);
        _addSchedule(12, 8);
        _mint(foundationSafe_, INITIAL_SUPPLY);
    }

    function transfersEnabled() public view returns (bool) {
        return transfersEnabledAt != 0;
    }

    function enableTransfers() external onlyFoundation {
        if (transfersEnabled()) revert TransfersAlreadyEnabled();
        transfersEnabledAt = block.timestamp;
        emit TransfersEnabled();
    }

    function addSchedule(uint16 firstUnlockMonths, uint16 instalments)
        external
        onlyFoundation
        returns (uint32)
    {
        return _addSchedule(firstUnlockMonths, instalments);
    }

    function _addSchedule(uint16 firstUnlockMonths, uint16 instalments)
        private
        returns (uint32 id)
    {
        if (instalments == 0) revert InvalidSchedule();
        id = ++scheduleCount;
        schedules[id] = Schedule(firstUnlockMonths, instalments);
        emit ScheduleAdded(id, firstUnlockMonths, instalments);
    }

    function distributeLocked(address recipient, uint256 amount, uint32 scheduleId)
        external
        onlyFoundation
    {
        if (scheduleId == 0 || scheduleId > scheduleCount) revert InvalidSchedule();
        if (amount == 0) revert InvalidAmount();
        _checkRecipient(recipient);
        _clearMaturedRequest(recipient);
        allocations[recipient] = Allocation(scheduleId, amount);
        _transfer(foundationSafe, recipient, amount);
        emit AllocationDistributed(recipient, scheduleId, amount);
    }

    /// @notice Remaining scheduled principal, excluding any independent balance.
    function lockedBalanceOf(address holder) public view returns (uint256) {
        Allocation memory allocation = allocations[holder];
        if (allocation.scheduleId == 0) return 0;
        uint256 anchor = transfersEnabledAt;
        if (!transfersEnabled()) return allocation.originalAmount;
        Schedule memory terms = schedules[allocation.scheduleId];
        uint256 months = UtcCalendar.elapsedMonths(anchor, block.timestamp);
        if (months < terms.firstUnlockMonths) return allocation.originalAmount;
        uint256 due = 1 + (months - terms.firstUnlockMonths) / 3;
        if (due >= terms.instalments) return 0;
        // The fixed initial supply times any uint16 instalment count fits in uint256.
        return allocation.originalAmount - allocation.originalAmount * due / terms.instalments;
    }

    /// @notice Maximum ordinary spend now, including the global pre-listing restriction.
    function spendableBalanceOf(address holder) public view returns (uint256) {
        if (!transfersEnabled() && holder != foundationSafe) return 0;
        return balanceOf(holder) - lockedBalanceOf(holder);
    }

    function requestCustodyMove(address destination) external {
        address source = _msgSender();
        if (source == destination) revert InvalidRecipient();
        if (lockedBalanceOf(source) < 1) revert NoLockedAllocation();
        _checkRecipient(destination);
        CustodyRequest storage request = custodyRequests[source];
        if (request.destination != address(0)) revert PendingRequest();
        request.destination = destination;
        request.nonce++;
        emit CustodyMoveRequested(source, destination, request.nonce);
    }

    function cancelCustodyMove(uint96 nonce) external {
        address source = _msgSender();
        CustodyRequest storage request = custodyRequests[source];
        if (request.destination == address(0) || request.nonce != nonce) revert InvalidRequest();
        delete request.destination;
        emit CustodyMoveCancelled(source, nonce);
    }

    function declineCustodyMove(address source, address destination, uint96 nonce)
        external
        onlyFoundation
    {
        _consumeRequest(source, destination, nonce);
        emit CustodyMoveDeclined(source, nonce);
    }

    /// @notice The Safe's approval executes the requested move atomically.
    function approveCustodyMove(address source, address destination, uint96 nonce)
        external
        onlyFoundation
    {
        _consumeRequest(source, destination, nonce);
        uint256 amount = lockedBalanceOf(source);
        if (amount < 1) revert NoLockedAllocation();
        _checkRecipient(destination);
        _clearMaturedRequest(destination);
        allocations[destination] = allocations[source];
        delete allocations[source];
        // The sole pre-activation exception. Keep ERC20 balance checks, Transfer and vote checkpoints.
        super._update(source, destination, amount);
        emit CustodyMoved(source, destination, nonce, amount);
    }

    function _consumeRequest(address source, address destination, uint96 nonce) private {
        CustodyRequest storage request = custodyRequests[source];
        if (
            destination == address(0) || request.destination != destination
                || request.nonce != nonce
        ) {
            revert InvalidRequest();
        }
        delete request.destination;
    }

    /// @dev Keep the nonce across successive allocations, even if a custodian is reused.
    function _clearMaturedRequest(address holder) private {
        CustodyRequest storage request = custodyRequests[holder];
        if (request.destination != address(0)) {
            delete request.destination;
            emit CustodyMoveCancelled(holder, request.nonce);
        }
    }

    function _checkRecipient(address recipient) private view {
        if (recipient == address(0) || recipient == foundationSafe || recipient == address(this)) {
            revert InvalidRecipient();
        }
        if (lockedBalanceOf(recipient) != 0) revert ActiveAllocation();
    }

    function _update(address from, address to, uint256 value) internal override(ERC20, ERC20Votes) {
        if (from != address(0) && from != foundationSafe) {
            if (!transfersEnabled()) revert TransfersDisabled();
            if (from != to && allocations[from].scheduleId != 0) {
                uint256 balance = balanceOf(from);
                uint256 floor = lockedBalanceOf(from);
                if (value <= balance && balance - value < floor) revert LockedBalance();
            }
        }
        super._update(from, to, value);
    }

    function nonces(address owner) public view override(ERC20Permit, Nonces) returns (uint256) {
        return super.nonces(owner);
    }
}
