// SPDX-License-Identifier: MIT
pragma solidity 0.8.37;

library UtcCalendar {
    /// @dev Whole UTC months with anniversaries clamped to the last day of shorter months.
    function elapsedMonths(uint256 anchor, uint256 timestamp) internal pure returns (uint256) {
        (uint256 startMonth, uint256 startDay) = _monthAndDay(anchor / 1 days);
        uint256 today = (timestamp - anchor % 1 days) / 1 days;
        (uint256 nextMonth, uint256 nextDay) = _monthAndDay(today + 1);
        // Looking one day ahead makes month ends uniform: on the last day, tomorrow is day 1
        // of the next month, so subtracting one counts the current month as fully reached.
        return nextMonth - startMonth - (nextDay <= startDay ? 1 : 0);
    }

    /// @dev Gregorian month index and day of month, using Howard Hinnant's civil_from_days.
    // slither-disable-start divide-before-multiply
    function _monthAndDay(uint256 epochDay) private pure returns (uint256 month, uint256 day) {
        uint256 daysSinceMarch = epochDay + 719468; // March 1, year 0
        uint256 dayOfEra = daysSinceMarch % 146097;
        uint256 yearOfEra =
            (dayOfEra - dayOfEra / 1460 + dayOfEra / 36524 - dayOfEra / 146096) / 365;
        uint256 dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100);
        uint256 marchMonth = (5 * dayOfYear + 2) / 153;
        month = (daysSinceMarch / 146097 * 400 + yearOfEra) * 12 + marchMonth;
        day = dayOfYear - (153 * marchMonth + 2) / 5 + 1;
    }
    // slither-disable-end divide-before-multiply
}
