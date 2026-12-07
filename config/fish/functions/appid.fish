function appid --description "Get macOS application bundle identifier"
    if test (count $argv) -lt 1; or test -z "$argv[1]"
        echo "Usage: appid <AppName>"
        echo "Example: appid Safari"
        return 1
    end

    osascript -e (printf 'id of app "%s"' "$argv[1]")
end
