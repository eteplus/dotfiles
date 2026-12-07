function _load_posix_file --description "Load POSIX export/alias files into Fish"
    set -l file $argv[1]
    test -f "$file"; or return 0

    # Use bass when installed for full POSIX shell compatibility
    if functions -q bass
        bass source "$file"
        return $status
    end

    # Zero-dependency fallback for standard `export KEY=VALUE` and `alias name=cmd` lines
    while read -l line
        set line (string trim -- "$line")
        test -z "$line"; and continue
        string match -qr '^#' -- "$line"; and continue

        if set -l m (string match -r '^export\s+([A-Za-z_][A-Za-z0-9_]*)=(.*)$' -- "$line")
            set -l key $m[2]
            set -l raw (string trim -- "$m[3]")
            if string match -qr '^".*"$' -- "$raw"; or string match -qr "^'.*'\$" -- "$raw"
                set raw (string sub -s 2 -e -1 -- "$raw")
            end
            set -gx $key "$raw"
        else if set -l m (string match -r '^alias\s+([A-Za-z0-9_.-]+)=(.*)$' -- "$line")
            set -l name $m[2]
            set -l raw (string trim -- "$m[3]")
            if string match -qr '^".*"$' -- "$raw"; or string match -qr "^'.*'\$" -- "$raw"
                set raw (string sub -s 2 -e -1 -- "$raw")
            end
            alias $name "$raw"
        end
    end < "$file"
end
