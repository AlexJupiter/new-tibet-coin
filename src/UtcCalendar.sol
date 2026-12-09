// SPDX-License-Identifier: MIT
pragma solidity 0.8.37;

/// @dev Whole calendar months since an anchor, preserving its UTC time of day.
/// Gregorian civil-date decomposition follows Howard Hinnant's civil_from_days.
library UtcCalendar {
    function elapsedMonths(uint256 anchor, uint256 timestamp) internal pure returns (uint256) {
        (uint256 startYear, uint256 startMonth, uint256 startDay) = _date(anchor);
        (uint256 year, uint256 month, uint256 day) = _date(timestamp);
        uint256 months = 12 * (year - startYear) + month - startMonth;
        uint256 lastDay = _daysInMonth(year, month);
        uint256 anniversaryDay = startDay < lastDay ? startDay : lastDay;
        if (day < anniversaryDay || (day == anniversaryDay && timestamp % 1 days < anchor % 1 days))
        {
            return months - 1;
        }
        return months;
    }

    // Each quotient deliberately counts complete calendar cycles or months.
    // slither-disable-start divide-before-multiply
    function _date(uint256 timestamp)
        private
        pure
        returns (uint256 year, uint256 month, uint256 day)
    {
        // Count from March 1, year 0 so February ends each 400-year cycle.
        uint256 daysSinceMarch = timestamp / 1 days + 719468;
        uint256 dayOfEra = daysSinceMarch % 146097;
        uint256 yearOfEra =
            (dayOfEra - dayOfEra / 1460 + dayOfEra / 36524 - dayOfEra / 146096) / 365;
        year = daysSinceMarch / 146097 * 400 + yearOfEra;
        uint256 dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100);
        uint256 marchMonth = (5 * dayOfYear + 2) / 153;
        day = dayOfYear - (153 * marchMonth + 2) / 5 + 1;
        if (marchMonth < 10) return (year, marchMonth + 3, day);
        return (year + 1, marchMonth - 9, day);
    }

    // slither-disable-end divide-before-multiply

    function _daysInMonth(uint256 year, uint256 month) private pure returns (uint256) {
        if (month == 2) {
            bool leap = year % 4 == 0 && (year % 100 != 0 || year % 400 == 0);
            return leap ? 29 : 28;
        }
        return month == 4 || month == 6 || month == 9 || month == 11 ? 30 : 31;
    }
}
