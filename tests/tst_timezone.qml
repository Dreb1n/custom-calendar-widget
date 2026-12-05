import QtQuick 2.15
import QtTest 1.15
import "../contents/ui/DateFormatter.js" as DateFormatter
import "../contents/ui/config/ConfigData.js" as ConfigData

TestCase {
    name: "TimezoneTests"

    function parseUtcOffsetHours(tzStr) {
        const m = tzStr.match(/^(?:UTC|GMT)?\s*([+-])\s*(\d{1,2})(?::(\d{2}))?$/i);
        if (!m)
            return null;
        const sign = m[1] === "-" ? -1 : 1;
        const h = parseInt(m[2], 10);
        const mins = m[3] ? parseInt(m[3], 10) : 0;
        return sign * (h + mins / 60);
    }

    function formatMinutesOfDay(totalMinutes) {
        const mod = ((Math.round(totalMinutes) % 1440) + 1440) % 1440;
        const h = Math.floor(mod / 60);
        const m = mod % 60;
        return (h < 10 ? "0" : "") + h + ":" + (m < 10 ? "0" : "") + m;
    }

    function test_timezones_differ_from_local_and_each_other() {
        // Fixed instant: Aug 7, 2026 12:00:00 UTC
        const date = new Date(Date.UTC(2026, 7, 7, 12, 0, 0));

        const ny = DateFormatter.format(date, "HH:i", "America/New_York");
        const london = DateFormatter.format(date, "HH:i", "Europe/London");
        const tokyo = DateFormatter.format(date, "HH:i", "Asia/Tokyo");
        const kolkata = DateFormatter.format(date, "HH:i", "Asia/Kolkata");
        const utc = DateFormatter.format(date, "HH:i", "UTC");

        compare(ny, "08:00", "America/New_York must not fall back to local time");
        compare(london, "13:00", "Europe/London must resolve BST in August");
        compare(tokyo, "21:00", "Asia/Tokyo must resolve JST");
        compare(kolkata, "17:30", "Asia/Kolkata must resolve half-hour IST offset");
        compare(utc, "12:00", "UTC must resolve 12:00");

        verify(ny !== london && london !== tokyo && tokyo !== kolkata && ny !== utc,
               "Distinct timezones must display distinct times");
    }

    function test_all_config_presets_supported() {
        const date = new Date(Date.UTC(2026, 7, 7, 12, 0, 0));
        const options = ConfigData.timezoneOptions;
        verify(options.length > 10, "ConfigData.timezoneOptions must be populated");

        for (let i = 0; i < options.length; i++) {
            const opt = options[i];
            const val = opt.value;
            if (!val || val === "__CUSTOM__")
                continue;

            const formatted = DateFormatter.format(date, "HH:i", val);
            verify(/^\d{2}:\d{2}$/.test(formatted), "Preset " + val + " must format to HH:i, got: " + formatted);

            const fixedOffset = parseUtcOffsetHours(val);
            if (fixedOffset !== null) {
                const expected = formatMinutesOfDay(12 * 60 + fixedOffset * 60);
                compare(formatted, expected, "Fixed offset preset " + val + " must match calculated UTC offset");
            } else if (val !== "UTC") {
                verify(DateFormatter.isKnownTimezone(val), "IANA preset " + val + " must exist in DateFormatter SYSTEM_TZ_DATA");
                if (val !== "Europe/London" && val !== "Europe/Dublin") {
                    // In August, London/Dublin are UTC+1; no non-UTC IANA preset in ConfigData is UTC+0 in August
                    verify(formatted !== "12:00", "IANA preset " + val + " in August should resolve away from UTC 12:00");
                }
            }
        }
    }

    function test_dst_transitions() {
        // US DST 2026: starts March 8 07:00 UTC (NY), ends Nov 1 06:00 UTC (NY)
        compare(DateFormatter.format(new Date(Date.UTC(2026, 2, 8, 6, 59, 0)), "HH:i", "America/New_York"), "01:59");
        compare(DateFormatter.format(new Date(Date.UTC(2026, 2, 8, 7, 0, 0)), "HH:i", "America/New_York"), "03:00");
        compare(DateFormatter.format(new Date(Date.UTC(2026, 10, 1, 5, 59, 0)), "HH:i", "America/New_York"), "01:59");
        compare(DateFormatter.format(new Date(Date.UTC(2026, 10, 1, 6, 0, 0)), "HH:i", "America/New_York"), "01:00");

        // EU DST 2026: starts March 29 01:00 UTC, ends Oct 25 01:00 UTC
        compare(DateFormatter.format(new Date(Date.UTC(2026, 2, 29, 0, 59, 0)), "HH:i", "Europe/London"), "00:59");
        compare(DateFormatter.format(new Date(Date.UTC(2026, 2, 29, 1, 0, 0)), "HH:i", "Europe/London"), "02:00");
        compare(DateFormatter.format(new Date(Date.UTC(2026, 9, 25, 0, 59, 0)), "HH:i", "Europe/London"), "01:59");
        compare(DateFormatter.format(new Date(Date.UTC(2026, 9, 25, 1, 0, 0)), "HH:i", "Europe/London"), "01:00");

        // Southern Hemisphere (Sydney): winter standard (Jul) vs summer DST (Jan)
        compare(DateFormatter.format(new Date(Date.UTC(2026, 6, 15, 12, 0, 0)), "HH:i", "Australia/Sydney"), "22:00");
        compare(DateFormatter.format(new Date(Date.UTC(2026, 0, 15, 12, 0, 0)), "HH:i", "Australia/Sydney"), "23:00");
    }

    function test_fractional_offsets_and_midnight_rollover() {
        // UTC+5:45 / UTC+12:45 / half-hour timezone
        const base = new Date(Date.UTC(2026, 7, 7, 18, 30, 0)); // Fri Aug 7 18:30 UTC
        compare(DateFormatter.format(base, "dddd yyyy-MM-dd HH:i", "Asia/Tokyo", "C"), "Saturday 2026-08-08 03:30");
        compare(DateFormatter.format(base, "dddd yyyy-MM-dd HH:i", "Asia/Kolkata", "C"), "Saturday 2026-08-08 00:00");
        compare(DateFormatter.format(base, "dddd yyyy-MM-dd HH:i", "UTC+5:45", "C"), "Saturday 2026-08-08 00:15");
        compare(DateFormatter.format(base, "dddd yyyy-MM-dd HH:i", "America/New_York", "C"), "Friday 2026-08-07 14:30");
    }

    function test_plasma_time_engine_integration() {
        var ds = null;
        try {
            ds = Qt.createQmlObject(
                'import QtQuick; import org.kde.plasma.plasma5support as Plasma5Support; ' +
                'Plasma5Support.DataSource { engine: "time"; connectedSources: ["America/New_York", "Asia/Tokyo", "Pacific/Chatham"] }',
                this,
                "plasmaTimeSourceTest"
            );
        } catch (e) {
            // Qt 5 qmltestrunner does not ship Plasma 6 Plasma5Support; skip only the Plasma5Support check on Qt 5.
            return;
        }

        verify(ds !== null, "Plasma5Support.DataSource should instantiate on Plasma 6");
        tryVerify(function() {
            return ds.data && ds.data["America/New_York"] && ds.data["America/New_York"].Offset !== undefined
                && ds.data["Asia/Tokyo"] && ds.data["Asia/Tokyo"].Offset !== undefined
                && ds.data["Pacific/Chatham"] && ds.data["Pacific/Chatham"].Offset !== undefined;
        }, 2000, "Plasma time DataSource must populate timezone offsets");

        const nyOffHours = ds.data["America/New_York"].Offset / 3600;
        const tokyoOffHours = ds.data["Asia/Tokyo"].Offset / 3600;
        const chathamOffHours = ds.data["Pacific/Chatham"].Offset / 3600;

        verify(nyOffHours === -5 || nyOffHours === -4, "NY offset from Plasma must be -5 or -4, got " + nyOffHours);
        compare(tokyoOffHours, 9, "Tokyo offset from Plasma must be +9");
        verify(chathamOffHours === 12.75 || chathamOffHours === 13.75, "Chatham offset from Plasma must be +12.75 or +13.75");

        const now = new Date();
        const nyViaOverride = DateFormatter.format(now, "HH:i", "America/New_York", "", nyOffHours);
        const tokyoViaOverride = DateFormatter.format(now, "HH:i", "Asia/Tokyo", "", tokyoOffHours);
        verify(nyViaOverride !== tokyoViaOverride, "Live Plasma offsets must produce different times for NY and Tokyo");

        ds.destroy();
    }
}
