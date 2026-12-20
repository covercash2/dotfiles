use lib.nu *

export def sysd [
	service?: string@"sysd services"
] {
	if $service == null {
		systemctl
	} else {
		let args = [
			status
      "--no-pager"
			$service
		]

		run-external systemctl ...$args
	}
}

export def "sysd unit-types" [] {
	[
		device
		mount
		service
		slice
		socket
		target
	]
}

# list systemd units currently in memory
export def "sysd list-units" [
  --user
] {
  let executable = [
    sudo systemctl
  ]
	let args = [
		--no-pager
		--output=json
	]
  let command = [
    list-units
  ]

  let args = if $user {
    $args ++ ["--user"]
  } else {
    $args
  }

  let full_command = $executable ++ $command ++ $args

  print $full_command
	run-external ...$full_command
	| from json
	| insert type {|row| $row.unit | parse --regex '.+\.(?P<type>\w+)' | get type.0 }
	| update unit {|row| $row.unit | parse --regex '(?P<name>.+)\.\w+' | get name.0 }
	| rename --column { unit: name }
}

export def "sysd services" [] {
	sysd list-units
	| where {|unit| $unit.type == service}
}

export def "sysd service_names" [] {
	sysd services
	| get name
}

export def "sysd logs" [
	service_name: string@"sysd service_names"
	--lines: int = 100 # number of entries to show
  --og-columns # use the original column names
] {
	let args = [
    sudo
		journalctl
		--catalog # show extra explanations where available
		$"--lines=($lines)" # number of entries to show
		--no-pager
		--output=json
		--unit $service_name]

  let result = xrun ...$args

#	let result = run-external sudo ...$args
#	| lines
#	| each {|line| $line | from json }

  if (not $og_columns) {
    ($result
    | rename --block {str snake-case}
    | move message --first
    | each {|line| $line | message parse}
    )
  } else {
    $result
  }
}

# the logs from systemd often come as raw ASCII for some reason.
# mapping each int to a `char` seems to fix it.
def "message parse" [] {
  $in
  | update message {|entry|
      let message = $entry.message
      match $message {
        [..] => $"($message | each {|c| char --integer $c} | str join)"
        _ => $message
      }
    }
}

export def "sysd logs message" [
	service_name: string@"sysd service_names"
	--lines: int = 100 # number of entries to show
] {
  (sysd logs $service_name --lines $lines
  | get message
  | from json
  )
}

# print the user information for a systemd service
export def "sysd user" [
  service_name: string@"sysd service_names"
] {
  let output = systemctl show -pUser,UID $service_name

  # output is like:
  # User=zwavejs-ui
  # UID=1001

  ($output
    # split lines into a record
    | lines
    | each {|line| $line
      | split row "="
      | { $in.0: $in.1 }
    }
    | reduce {|it| merge $it}
  )
}
