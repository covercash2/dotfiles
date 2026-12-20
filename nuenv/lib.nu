
export def xrun [...args] {
  print $"(ansi white_bold)($args | str join " ")(ansi reset)"

  run-external ...$args
}
