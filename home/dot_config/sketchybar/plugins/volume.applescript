on run argv
    set currentSettings to get volume settings
    set level to output volume of currentSettings
    set muted to output muted of currentSettings
    if level is missing value then return "-1 false"
    if (count of argv) is 1 then
        set delta to item 1 of argv as integer
        set level to level + delta * 5
        if level < 0 then set level to 0
        if level > 100 then set level to 100
        set volume output volume level
        if level > 0 then
            set volume output muted false
            set muted to false
        end if
    end if
    return (level as text) & " " & (muted as text)
end run
