# Renders Claude Code's status line from the JSON it pipes in.
# $account names the config directory in use, empty for ~/.claude.

def color(p): if p >= 80 then 31 elif p >= 50 then 33 else 32 end;
def percent(p): "\u001b[\(color(p))m\(p)%\u001b[0m";

# A window disappears once it resets, and only subscriptions have them.
def limit(name; window; format):
  window // empty
  | "\(name) \(percent(.used_percentage)) \u001b[2m↻ \(.resets_at | strflocaltime(format))\u001b[0m";

[
  (if $account != "" then "\u001b[35m\($account)\u001b[0m" else empty end),
  .model.display_name,
  (.context_window.used_percentage // empty | "ctx \(percent(.))"),
  limit("5h"; .rate_limits.five_hour; "%H:%M"),
  limit("7d"; .rate_limits.seven_day; "%a %H:%M")
]
| join(" \u001b[2m·\u001b[0m ")
