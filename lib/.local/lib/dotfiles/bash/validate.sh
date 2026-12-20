#!/bin/bash
#
# Validation functions.

# Check if an environment variable exists. Exits with error if not.
#
# $1: environment variable name.
validate_env_var_exists() {
	if [[ ! -v $1 ]]; then
		echo "'$1' environment variable is not set. Aborting..." >&2
		exit 1
	fi
}

# Check if has exactly the desire number of arguments.
#
# $1: desired number of arguments.
# $2..n: the arguments itself. NOT the number of arguments.
validate_num_args() {
	local num_args="$1"
	shift

	if (( $# != num_args )); then
		echo "Must provide $num_args arguments, but has been provided $#" >&2
		exit 1
	fi
}

# Check if has at least the desire number of arguments.
#
# $1: desired number of arguments.
# $2..n: the arguments itself. NOT the number of arguments.
validate_min_num_args() {
	local num_args="$1"
	shift

	if (( $# < num_args )); then
		echo "Must provide at least $num_args arguments, but has been provided $#" >&2
		exit 1
	fi
}

# Check if has at most the desire number of arguments.
#
# $1: desired number of arguments.
# $2..n: the arguments itself. NOT the number of arguments.
validate_max_num_args() {
	local num_args="$1"
	shift

	if (( $# > num_args )); then
		echo "Must provide at most $num_args arguments, but has been provided $#" >&2
		exit 1
	fi
}
