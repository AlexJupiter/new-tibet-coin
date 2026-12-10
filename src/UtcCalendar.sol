// SPDX-License-Identifier: MIT
pragma solidity 0.8.37;

library UtcCalendar {
    /// @dev Whole UTC months with anniversaries clamped to the last day of shorter months.
    function elapsedMonths(uint256 anchor, uint256 end) internal pure returns (uint256) {
        (uint256 startMonth, uint256 startDay) = _monthAndDay(anchor / 1 days);
        // At the anchor's UTC time, look one day ahead to clamp month-end anniversaries.
        (uint256 nextMonth, uint256 nextDay) = _monthAndDay((end - anchor % 1 days) / 1 days + 1);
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
        uint256 scaledDay = 5 * dayOfYear + 2; // Five-month groups from March span 153 days.
        month = (daysSinceMarch / 146097 * 400 + yearOfEra) * 12 + scaledDay / 153;
        day = scaledDay % 153 / 5 + 1;
    }
    // slither-disable-end divide-before-multiply
}
