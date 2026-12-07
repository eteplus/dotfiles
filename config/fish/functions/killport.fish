function killport --description "Kill processes listening on a port"
    set -l port ""
    set -l force 0

    for arg in $argv
        switch $arg
            case --force -f
                set force 1
            case '*'
                set port $arg
        end
    end

    if test -z "$port"
        echo "Usage: killport <port> [--force|-f]"
        return 1
    end

    set -l pids (lsof -ti:$port)

    if test (count $pids) -eq 0
        echo "No process found on port $port"
        return 0
    end

    echo "Killing process on port $port: $pids"

    if test $force -eq 1
        kill -9 $pids
    else
        kill $pids
    end
end
