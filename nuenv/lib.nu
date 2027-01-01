type Args = list<string>

export def xrun [
  args: Args
  --json
] {
  print $"(ansi white_bold)($args | str join " ")(ansi reset)"

  run-external ...$args
}
