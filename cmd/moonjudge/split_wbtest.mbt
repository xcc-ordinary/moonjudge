// Whitebox regression: quote-aware command splitting.

///|
test "split_cmd respects double quotes" {
  let (p, a) = split_cmd("pwsh -NoProfile -Command \"Write-Output  hello\"")
  assert_eq(p, "pwsh")
  assert_eq(a, ["-NoProfile", "-Command", "Write-Output  hello"])
}

///|
test "split_cmd plain tokens and empty input" {
  let (p, a) = split_cmd("cmd.exe /c echo 42")
  assert_eq(p, "cmd.exe")
  assert_eq(a, ["/c", "echo", "42"])
  let (p2, a2) = split_cmd("   ")
  assert_eq(p2, "")
  assert_eq(a2, [])
}

///|
test "split_cmd keeps empty quoted argument" {
  let (p, a) = split_cmd("prog \"\" x")
  assert_eq(p, "prog")
  assert_eq(a, ["", "x"])
}
