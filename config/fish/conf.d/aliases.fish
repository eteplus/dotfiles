if status is-interactive
    alias vim 'nvim'
    alias vi 'nvim'
    alias zshrc 'nvim ~/.zshrc'
    alias fishrc 'nvim ~/.config/fish/config.fish'
    alias sfishrc 'source ~/.config/fish/config.fish'
    alias lspath 'string join \n $PATH'
    alias awdl-off 'sudo ifconfig awdl0 down'
    alias awdl-on 'sudo ifconfig awdl0 up'
    alias rm-duplicates-open-with '/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -kill -r -domain local -domain system -domain user'
    alias rm-unused-images "docker images -a | grep none | awk '{ print \$3; }' | xargs docker rm"
    alias surge-cli '/Applications/Surge.app/Contents/Applications/surge-cli'
end
