import QtQuick 2.15
import QtTest 1.15
import "../contents/ui/DateFormatter.js" as DateFormatter

TestCase {
    name: "DateFormatterTests"

    function test_basic_formatting() {
        // Friday August 7, 2026 00:05:09 UTC
        const early = new Date(Date.UTC(2026, 7, 7, 0, 5, 9));
        compare(DateFormatter.format(early, "yyyy-MM-dd YYYY-mm-dd yy YY", "UTC"), "2026-08-07 2026-08-07 26 26");
        compare(DateFormatter.format(early, "HH:i:ss H:MN:s hh:i A h:i a", "UTC"), "00:05:09 0:05:9 12:05 AM 12:05 am");
        compare(DateFormatter.format(early, "DDDD DDD dddd ddd eeee eee", "UTC", "C"), "FRIDAY FRI Friday Fri friday fri");
        compare(DateFormatter.format(early, "MMMM MMM mmmm mmm", "UTC", "C"), "AUGUST AUG August Aug");

        // Noon & afternoon 12h/24h checks
        const noon = new Date(Date.UTC(2026, 7, 7, 12, 0, 0));
        compare(DateFormatter.format(noon, "HH:i hh:i A h a", "UTC"), "12:00 12:00 PM 12 pm");
        const afternoon = new Date(Date.UTC(2026, 7, 7, 15, 45, 30));
        compare(DateFormatter.format(afternoon, "HH:i:ss H hh:i A h:i a", "UTC"), "15:45:30 15 03:45 PM 3:45 pm");

        // Unix timestamp X
        compare(DateFormatter.format(noon, "X", "UTC"), String(Math.floor(noon.getTime() / 1000)));

        // Escaped brackets
        compare(DateFormatter.format(noon, "do [of] mmmm, yyyy [] [in] TZ", "Asia/Tokyo", "C"), "7th of August, 2026  in Asia/Tokyo");

        // Empty / null inputs
        compare(DateFormatter.format(noon, "", "UTC"), "");
        compare(DateFormatter.format(noon, null, "UTC"), "");
        verify(DateFormatter.format(null, "yyyy", "UTC").length === 4, "Null date should default to current time");
    }

    function test_ordinals_and_iso_weeks() {
        const expectedOrdinals = {
            1: "1st", 2: "2nd", 3: "3rd", 4: "4th",
            11: "11th", 12: "12th", 13: "13th",
            21: "21st", 22: "22nd", 23: "23rd", 31: "31st"
        };
        for (const dayStr in expectedOrdinals) {
            const dayNum = parseInt(dayStr, 10);
            const d = new Date(Date.UTC(2026, 0, dayNum, 12, 0, 0));
            compare(DateFormatter.format(d, "do", "UTC"), expectedOrdinals[dayStr]);
            compare(DateFormatter.format(d, "DO", "UTC"), expectedOrdinals[dayStr].toUpperCase());
        }

        // ISO Week edge cases
        compare(DateFormatter.format(new Date(Date.UTC(2025, 11, 29, 12, 0, 0)), "WW W", "UTC"), "01 1");
        compare(DateFormatter.format(new Date(Date.UTC(2021, 0, 1, 12, 0, 0)), "WW W", "UTC"), "53 53");
        compare(DateFormatter.format(new Date(Date.UTC(2026, 7, 7, 12, 0, 0)), "WW W", "UTC"), "32 32");
    }

    function test_locale_resolution() {
        const date = new Date(Date.UTC(2026, 7, 7, 12, 0, 0));

        // Test French locale ("fr_FR") -> "août" / "vendredi"
        const frMonth = DateFormatter.format(date, "MMMM", "UTC", "fr_FR");
        verify(frMonth.toLowerCase().indexOf("août") !== -1 || frMonth.toLowerCase().indexOf("aout") !== -1, "French month name should resolve to août");

        // Test German locale ("de_DE") -> "Freitag"
        const deDay = DateFormatter.format(date, "dddd", "UTC", "de_DE");
        verify(deDay.toLowerCase().indexOf("freitag") !== -1, "German day name should resolve to Freitag");

        // Test Spanish locale ("es_ES") -> "viernes"
        const esDay = DateFormatter.format(date, "dddd", "UTC", "es_ES");
        verify(esDay.toLowerCase().indexOf("viernes") !== -1, "Spanish day name should resolve to viernes");

        // Test Japanese locale ("ja_JP") -> non-empty localized month/day
        const jaDay = DateFormatter.format(date, "dddd", "UTC", "ja_JP");
        verify(jaDay.length > 0, "Japanese day name should resolve");

        // Test C / English locale ("C") -> "August" / "Friday"
        compare(DateFormatter.format(date, "MMMM", "UTC", "C").toUpperCase(), "AUGUST");
        compare(DateFormatter.format(date, "dddd", "UTC", "C").toUpperCase(), "FRIDAY");

        // Test default / local / invalid locale fallback safety
        verify(DateFormatter.format(date, "dddd", "UTC", "System Default").length > 0);
        verify(DateFormatter.format(date, "dddd", "UTC", "xx_INVALID_99").length > 0);
    }

    function test_external_iana_timezones() {
        // Summer date: Friday August 7, 2026 12:00:00 UTC
        const summerDate = new Date(Date.UTC(2026, 7, 7, 12, 0, 0));

        // Verify numeric offset strings
        compare(DateFormatter.format(summerDate, "HH:i", "UTC-5"), "07:00");
        compare(DateFormatter.format(summerDate, "HH:i", "UTC+3"), "15:00");
        compare(DateFormatter.format(summerDate, "HH:i", "GMT+5:30"), "17:30");

        // Verify IANA timezone resolution in summer (DST active in Northern Hemisphere)
        compare(DateFormatter.format(summerDate, "HH:i", "America/New_York"), "08:00");
        compare(DateFormatter.format(summerDate, "HH:i", "America/Chicago"), "07:00");
        compare(DateFormatter.format(summerDate, "HH:i", "America/Los_Angeles"), "05:00");
        compare(DateFormatter.format(summerDate, "HH:i", "Europe/London"), "13:00");
        compare(DateFormatter.format(summerDate, "HH:i", "Europe/Paris"), "14:00");
        compare(DateFormatter.format(summerDate, "HH:i", "Asia/Tokyo"), "21:00");
        compare(DateFormatter.format(summerDate, "HH:i", "Asia/Kolkata"), "17:30");
        compare(DateFormatter.format(summerDate, "HH:i", "Australia/Sydney"), "22:00");
        compare(DateFormatter.format(summerDate, "HH:i", "Australia/Lord_Howe"), "22:30");

        // Verify case-insensitive IANA lookup and aliases
        compare(DateFormatter.format(summerDate, "HH:i", "america/new_york"), "08:00");
        compare(DateFormatter.format(summerDate, "HH:i", "Tokyo"), "21:00");

        // Verify TZ_OFFSET token and live offset override (e.g. Pacific/Chatham +12:45)
        compare(DateFormatter.format(summerDate, "HH:i TZ_OFFSET", "Asia/Tokyo"), "21:00 +09:00");
        compare(DateFormatter.format(summerDate, "HH:i TZ_OFFSET", "Pacific/Chatham", "", 12.75), "00:45 +12:45");

        // Winter date: Thursday January 15, 2026 12:00:00 UTC
        const winterDate = new Date(Date.UTC(2026, 0, 15, 12, 0, 0));
        compare(DateFormatter.format(winterDate, "HH:i", "America/New_York"), "07:00");
        compare(DateFormatter.format(winterDate, "HH:i", "Europe/London"), "12:00");
        compare(DateFormatter.format(winterDate, "HH:i", "Asia/Tokyo"), "21:00");
        compare(DateFormatter.format(winterDate, "HH:i", "Australia/Sydney"), "23:00");
        compare(DateFormatter.format(winterDate, "HH:i", "Pacific/Auckland"), "01:00");

        // Verify date rollover across midnight
        const lateUtc = new Date(Date.UTC(2026, 7, 7, 20, 0, 0));
        compare(DateFormatter.format(lateUtc, "yyyy-MM-dd HH:i", "Asia/Tokyo"), "2026-08-08 05:00");
    }

    function test_unclosed_bracket_safety() {
        const date = new Date(Date.UTC(2026, 7, 7, 12, 0, 0));

        // Testing unclosed brackets to make sure parser does not trigger infinite loop
        const res1 = DateFormatter.format(date, "yyyy [escaped text] [uncl", "UTC");
        compare(res1, "2026 escaped text [uncl");
    }

    function test_caching_and_boundaries() {
        const date = new Date(Date.UTC(2026, 7, 7, 12, 0, 0));

        // Repeating calls to verify token compilation cache checks
        for (let i = 0; i < 50; i++) {
            compare(DateFormatter.format(date, "yyyy-MM-dd", "UTC"), "2026-08-07");
        }
    }
}
