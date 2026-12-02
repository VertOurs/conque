# shellcheck shell=bash
# SPDX-FileCopyrightText: 2026 Conque contributors
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Failure reports for install and uninstall: a log of the run, the current
# step, and an ERR trap that turns a failing command into a clear message.

# Log of the last install or uninstall, kept outside the Conque data directory
# so that it exists even when that directory does not.
conque_log_file() { # install|uninstall
	printf '%s/conque/%s.log\n' "${XDG_STATE_HOME:-$HOME/.local/state}" "$1"
}

# Names the current step, for the failure report.
conque_step() { # phase
	CONQUE_STEP="$(msg "phase.$1")"
}

# Runs an operation with its output copied to its log file. Returns its status.
# Both tee and conque_log_target append, so details written only to the log
# are not overwritten by tee.
conque_run_logged() { # install|uninstall function args...
	local kind="$1" log
	shift
	log="$(conque_log_file "$kind")"
	mkdir -p "${log%/*}"
	CONQUE_FAILED_MARK="${log%/*}/.failed"
	rm -f "$CONQUE_FAILED_MARK"
	: >"$log"
	CONQUE_LOG_FILE="$log"
	"$@" 2>&1 | tee -a "$log"
}

# Where to send output that matters for diagnosis but would clutter the
# terminal: the current log file, or nowhere outside a logged run.
conque_log_target() {
	printf '%s\n' "${CONQUE_LOG_FILE:-/dev/null}"
}

# Starts reporting failures of an operation. The report ends with
# conque_<kind>_error_tail, which says what state the user is left in.
# During a logged run, every command is traced (set -x) to a separate file, so
# that the log can show the failed command exactly as it ran: BASH_COMMAND
# only holds its source text, with unexpanded variables.
conque_trap_errors() { # install|uninstall
	CONQUE_ERROR_KIND="$1"
	CONQUE_TRAP_LEVEL="$BASH_SUBSHELL"
	CONQUE_STEP=""
	CONQUE_TRACE=""
	# A trace already on (bash -x, or kcov measuring coverage) is left alone; the
	# log then shows the source text of the command.
	if [[ -n "${CONQUE_LOG_FILE:-}" && ! -o xtrace ]]; then
		CONQUE_TRACE="${CONQUE_LOG_FILE%.log}.trace"
		exec {CONQUE_TRACE_FD}>"$CONQUE_TRACE"
		BASH_XTRACEFD="$CONQUE_TRACE_FD"
		PS4='+conque> '
		set -x
	fi
	trap 'conque_on_error "$?" "$BASH_COMMAND"' ERR
}

# Ends the failure reports of a successful operation.
conque_untrap_errors() {
	{ set +x; } 2>/dev/null
	trap - ERR
	if [[ -n "${CONQUE_TRACE:-}" ]]; then
		exec {CONQUE_TRACE_FD}>&-
		rm -f "$CONQUE_TRACE"
	fi
	return 0
}

# Prints the failed command as it ran: the trace record just before the call
# of the trap at the operation level. Falls back to the source text.
conque_failed_command() { # source_text
	local exact=""
	if [[ -n "${CONQUE_TRACE:-}" && -r "$CONQUE_TRACE" ]]; then
		exact="$(awk '
			/^\+*conque> conque_on_error / { found = previous }
			{ previous = $0 }
			END { sub(/^\+*conque> /, "", found); print found }' "$CONQUE_TRACE")"
	fi
	printf '%s\n' "${exact:-$1}"
}

# ERR trap: reports the failed step (and in the log, the command), then exits with the command's
# status. Failures inside command substitutions are left to the caller, which
# fails in turn at the operation level. When conque_die has already explained
# the error, it leaves a marker and no second report is printed.
conque_on_error() { # status command
	local status="$1" command="$2"
	((BASH_SUBSHELL == CONQUE_TRAP_LEVEL)) || return 0
	{ set +x; } 2>/dev/null
	trap - ERR
	if [[ -z "${CONQUE_FAILED_MARK:-}" || ! -e "$CONQUE_FAILED_MARK" ]]; then
		# The exact command only goes to the log: it can be long and holds paths.
		printf '%s\n' "$(msg error.failed_command "$(conque_failed_command "$command")")" \
			>>"$(conque_log_target)"
		{
			printf '\n%s\n' "$(msg "error.${CONQUE_ERROR_KIND}_failed" "$CONQUE_STEP")"
			printf '%s\n' "$(msg error.exit_code "$status")"
			printf '%s\n' "$(msg error.log_file "$(conque_log_file "$CONQUE_ERROR_KIND")")"
			"conque_${CONQUE_ERROR_KIND}_error_tail"
		} >&2
	fi
	exit "$status"
}
