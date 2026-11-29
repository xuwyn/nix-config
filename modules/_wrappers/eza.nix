{promise, ...}: {
  options.flags.default = [
    "--group-directories-first"
    "--no-quotes"
    "--header"
    "--git"
    "--git-ignore"
    "--icons=always"
    "--classify" # append indicator (/, *, =, @, |)
    "--hyperlink" # make paths clickable in some terminals
  ];

  mutations."/zsh".extraPackages = promise ({result}: [result]);
  mutations."/bash".extraPackages = promise ({result}: [result]);
}
