// SPDX-License-Identifier: MIT
pragma solidity 0.8.37;

import { Test } from "forge-std/Test.sol";
import { UtcCalendar } from "../src/UtcCalendar.sol";

contract CalendarReferenceTest is Test {
    // Independent forward calendar: count days from January 1 and clamp the target day.
    function _length(uint256 year, uint256 month) private pure returns (uint256) {
        if (month == 2) return year % 4 == 0 && (year % 100 != 0 || year % 400 == 0) ? 29 : 28;
        return month == 4 || month == 6 || month == 9 || month == 11 ? 30 : 31;
    }

    function _timestamp(uint256 monthIndex, uint256 day, uint256 second)
        private
        pure
        returns (uint256)
    {
        uint256 year = monthIndex / 12;
        uint256 month = 1 + monthIndex % 12;
        uint256 y = year - 1;
        uint256 epochDays = 365 * (year - 1970) + (y / 4 - y / 100 + y / 400) - 477;
        for (uint256 m = 1; m < month; ++m) {
            epochDays += _length(year, m);
        }
        uint256 lastDay = _length(year, month);
        return (epochDays + (day < lastDay ? day : lastDay) - 1) * 1 days + second;
    }

    function testFuzzGregorianAnniversary(
        uint16 monthSeed,
        uint8 daySeed,
        uint32 secondSeed,
        uint32 horizonSeed
    ) public pure {
        uint256 month = 2000 * 12 + bound(uint256(monthSeed), 0, 4799);
        uint256 day = bound(uint256(daySeed), 1, _length(month / 12, 1 + month % 12));
        uint256 second = bound(uint256(secondSeed), 0, 1 days - 1);
        uint256 months =
            bound(uint256(horizonSeed), 1, uint256(type(uint16).max) * type(uint16).max);
        _assertAnniversary(month, day, second, months);
    }

    function testFebruaryBoundariesAcross400Years() public pure {
        for (uint256 year = 2000; year < 2400; ++year) {
            _assertAnniversary(year * 12, 31, 0, 1);
            _assertAnniversary(year * 12, 31, 1 days - 1, 2);
            _assertAnniversary(year * 12 + 1, _length(year, 2), 1, 12);
        }
    }

    function _assertAnniversary(uint256 month, uint256 day, uint256 second, uint256 months)
        private
        pure
    {
        uint256 start = _timestamp(month, day, second);
        uint256 anniversary = _timestamp(month + months, day, second);
        assertEq(UtcCalendar.elapsedMonths(start, anniversary - 1), months - 1);
        assertEq(UtcCalendar.elapsedMonths(start, anniversary), months);
        assertEq(UtcCalendar.elapsedMonths(start, anniversary + 1), months);
    }
}
