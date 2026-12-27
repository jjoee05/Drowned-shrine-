using System.Collections.Generic;
using System.Globalization;
using System.Text;
using Windows.Gaming.Input;

namespace DrownedShrine
{
    // Reads the controllers straight from the console. The web part never sees them, so it cannot draw a cursor, scroll or zoom.
    // One line per change: "pads" then for each pad  id;buttons;lx;ly;rx;ry;lt;rt  separated by "|".
    internal sealed class Pads
    {
        private readonly List<Gamepad> seats = new List<Gamepad>();
        private readonly StringBuilder text = new StringBuilder(160);
        private string last = "";

        public string Read()
        {
            var now = Gamepad.Gamepads;
            for (int i = 0; i < seats.Count; i++) if (seats[i] != null && !Has(now, seats[i])) seats[i] = null;
            foreach (var g in now) if (!seats.Contains(g)) { int free = seats.IndexOf(null); if (free >= 0) seats[free] = g; else seats.Add(g); }
            text.Clear(); text.Append("pads");
            for (int i = 0; i < seats.Count && i < 4; i++)
            {
                if (seats[i] == null) { text.Append("|-"); continue; }
                var r = seats[i].GetCurrentReading();
                text.Append('|').Append((uint)r.Buttons).Append(';'); N(r.LeftThumbstickX); N(-r.LeftThumbstickY); N(r.RightThumbstickX); N(-r.RightThumbstickY); N(r.LeftTrigger); N(r.RightTrigger);
            }
            var s = text.ToString(); if (s == last) return null; last = s; return s;
        }

        private void N(double v) => text.Append(v.ToString("0.000", CultureInfo.InvariantCulture)).Append(';');
        private static bool Has(IReadOnlyList<Gamepad> all, Gamepad g) { foreach (var q in all) if (q == g) return true; return false; }

        public void Rumble(int seat, double strong, double weak)
        {
            if (seat < seats.Count && seats[seat] != null) seats[seat].Vibration = new GamepadVibration { LeftMotor = strong, RightMotor = weak };
        }
    }
}
