#!/usr/bin/env bash
#
# test_hub_claim.sh - the two-terminal race test for the hub claim primitive.
#
# This is step 1 of the hub-coordination migration (section 9.7 of
# knowledge/plans/2026-09-04-salmon-science-foundry-concrete-plan.md) and it is
# the evidence the whole claim design rests on. Section 9.4 asserts that a claim
# is git's own compare-and-swap: an orphan commit can never fast-forward an
# existing ref, so a first claim succeeds if and only if nobody holds it, and
# every later record is a child of the tip you just read, so it succeeds if and
# only if nobody appended since you looked. This script is where that assertion
# stops being a claim about git and becomes a measurement.
#
# It runs entirely offline. It creates a bare repository in a temporary
# directory as a stand-in for the locks repository, clones it twice as a
# stand-in for two agents, and races them. No network, no GitHub repository, no
# API call, and no write of any kind to the repository this file lives in.
#
# WHAT IT PROVES
#
#   00 is a precondition rather than a proof: it says whether the fixture's own
#   queue configuration still carries every key the client requires, because a
#   fixture that has fallen behind turns the client assertions into SKIP lines
#   with a configuration message and a summary that reports nothing failed.
#
#   01 to 06 and 10 to 13 exercise plain git and need nothing but git. They are
#   the proof of the primitive and they are green before the client exists.
#
#   07 to 09, 14 to 15 and 16 to 20 exercise scripts/hub, because they are about
#   the client's behaviour rather than git's: whether its rejection vocabulary
#   recognises the output real git actually produced here, whether losing the
#   race and failing the call are different exit codes, whether a handoff
#   tip is refused for both a claim and a reclaim, and whether the four
#   protocol answers git cannot arbitrate are right. Those four are 16 (a
#   released claim ref is retryable work and must stay in `hub ready`), 17 and
#   18 (an expired self-claim is renewed against the ref, a live one is
#   idempotent), 19 (two claims by one agent cannot both pass a cap of one) and
#   20 (two first calls in one session agree about the agent's identity).
#
#   16 to 20 were added on 2026-09-10 from a review of the client, and each was
#   run RED against the client as it then stood before the fix that turns it
#   green.
#
#   22 and 23 came the same way, later the same day, from a review that read
#   the client against HUB.md's list of permitted writes: they are about what `hub done`
#   tells an agent to do next, which the client used to decide from the forge
#   and now decides from whether anyone but Brett has ever contributed to the
#   item's repository. Both were run RED first, 22 against the wording and 23
#   against the defect itself.
#
#   25 and 26 came from the third review round, on 2026-09-10, and each covers
#   something two documents already described as a control while nothing
#   measured it. 25 is the HUB_LOCKS_URL refusal: queue/config.yaml and HUB.md
#   both say the variable stops being an override once locks_repo is real, and
#   until this assertion existed the only evidence for that was the source. It
#   needs its own fixture, because every other queue here is aimed with that
#   variable and so depends on it being obeyed. 26 is the participation answer
#   at claim time, the pair to 22 and 23: those two check the same fact one
#   command later, after the branch is pushed, which in a shared repository is
#   after the breach.
#
#   27 to 30 came from the fourth round, also 2026-09-10, and each is a place
#   the client disagreed with itself. 27 is the reclaim cap: `hub claim`
#   refused at it and `hub ready` did not know it existed, so the list offered
#   work the claim then refused. 28 to 30 are the local lock that serializes
#   the concurrency cap, which judged a lock abandoned by its age alone: a
#   holder still running was broken (28) and its own release then deleted the
#   breaker's lock (30), while a holder that had died was waited on until the
#   age said otherwise (29). Each was run RED against the client that carried
#   the defect, with HUB_CLIENT pointing this file at that copy, before the
#   fix that turns it green.
#
#   31 to 34 came from the review of that fix, the same day. 31 and 32 are
#   the break itself: deciding a holder is dead and renaming the lock were two
#   steps with nothing joining them, so two waiters reading one dead pid could
#   both break, the second moving the first's live lock aside -- measured by
#   the reviewer at 2 of 30 rounds, and at 10 of 10 with 20 ms between the
#   two steps. 31 is the break lock that now serializes them, 32 is the race
#   run for real. 33 is the pid write failing after the file was created, the
#   shape a full disk gives, which left a lock with an empty pid that every
#   later process waited out. 34 is a refused rename, which used to spin the
#   waiter with no sleep and no count. Each was run RED the same way.
#
#   35 to 40 came from hub item B-187, on 2026-09-24, and are about which
#   checkout the queue is read from. The client reads queue/ from the checkout
#   it sits in, and a checkout behind origin's default branch answered "no
#   queue item" for an item filed since, listed a stale queue as though it
#   were current, and would have claimed an item origin had already closed. 35
#   is the item's retirement condition read literally, 36 the closed item, 37
#   ready, ready --set and doctor. 38 is `hub fresh`, asked by a current client
#   about a checkout whose own client is too old to know the question, which is
#   the one case no client can cover from inside. 39 is the two commands
#   staleness must not stop, beat and done; 40 a queue that is not in a
#   checkout at all.
#   Each was run RED against the client before B-187, the same way. They are
#   also why every fixture queue here is now a git checkout with a bare origin
#   beside it, rather than a plain directory: make_checkout says why.
#
#   41 came from Codex's first review of that change, pull request 156. Because
#   39 lets beat and done go ahead from a stale checkout, they and release also
#   took their push target from it, so a checkout whose locks_repo or
#   claim_ref_prefix origin had since changed pushed where the queue no longer
#   looks. 41 is every pushing command refusing that, from a stale checkout and
#   from a current one edited in place. It was run RED against both the client
#   before B-187 and the first version of the change.
#
#   42 and 43 cover two read-only workflow aids. 42 asks one item at a time
#   against absent, released, handed-off and live refs, then makes the locks
#   remote unreadable: status must not mistake a failed read for an absent ref.
#   It also keeps a resolved blocker visible in the raw queue field and refuses
#   malformed claim records rather than presenting them as a valid action.
#   43 checks that claim-time setup advice is shell-safe, appears again on an
#   idempotent claim, and does not itself create a worktree or workpad.
#   44 to 48 cover branchless chat handoffs: shared-member acceptance, solo
#   refusal, and participation read from origin rather than local queue edits.
#   Staged, unstaged, committed-ahead and local-only queue shapes are paired
#   with canonical shared, unrelated-dirt and ordinary branch-handoff controls.
#
#   49 came from hub item B-445, on 2026-11-24. From 2026-10-23, when the
#   hosted runner image became ubuntu-26.04, 19 failed on about a third of
#   runs as "rc 0 and 0, claim refs 2", under git 2.55.0, 2.56.0 and 2.56.1
#   alike, and on none before. That image's mkdir is the Rust coreutils, which
#   up to 0.10.0 reports success when it loses the race to create a directory,
#   and both the claim lock and the break lock were taken by mkdir. 49 has
#   mkdir report success for each lock in turn while somebody else holds it,
#   and the waiter must still wait. It was run RED against the client before
#   B-445, the same way, and it names the machine's own mkdir in a note.
#
#   50 and 51 came from Brett's retro of the hub's process, 2026-11-24, which
#   lets an orchestrating session claim for its workers by committing `state:
#   claimed` to origin's default branch (HUB.md, "Orchestrated work"). The
#   orchestrator reads the locks repository after that commit lands; 50 is the
#   client's half, a claim that asks origin again after its own push and
#   releases what it took if the item left ready in between. 51 is its control:
#   origin moves at the same moment and the item stays ready, so the claim
#   stands. 50 was run RED against the client before the change.
#
#   24, the fingerprint of the repository under test, is numbered last because
#   it runs last, and it keeps its number rather than being renumbered each
#   time assertions are appended. It was 16 until 16 to 20 arrived and 21 until
#   22 and 23 did; renumbering it again would break every reference to it, so
#   from 2026-09-10 new assertions take the next free number and 24 stays where
#   it is. The numbers are labels, not an order.
#
#   Where the client is absent, those report SKIP with the reason rather than
#   FAIL, because migration step 1 comes before step 2.
#   *That tolerance retires when scripts/hub is committed*, at which point the
#   continuous-integration job sets HUB_TEST_REQUIRE_CLIENT=1 and a skip
#   becomes a failure. Left permanently tolerant, this file would be a guard
#   reporting success while checking five fewer things than it says it checks.
#   The client was committed and `.github/workflows/hub-queue.yml` sets that
#   variable as of 2026-09-09, so the tolerance is spent: a skip in continuous
#   integration is a failure there now.
#
#   Until 2026-09-09 nothing ran this file. The workflow ran pytest, which
#   collects `test_*.py`, so a bash script sat beside the Python tests and was
#   executed nowhere while the job reported success. That is worth keeping in
#   the header because it is the same failure the assertions below are about: a
#   green mark standing in for a measurement nobody took.
#
# THE ONE FINDING WORTH READING BEFORE THE CODE
#
#   A push that loses the race does not always say the same thing. Measured on
#   2026-09-09, git 2.50.1, against a local bare repository:
#
#     sequential loser  ! [rejected]        <sha> -> claim/B-53 (fetch first)
#     simultaneous      remote: error: cannot lock ref 'refs/heads/claim/B-53':
#     loser                    reference already exists
#                       ! [remote rejected] <sha> -> claim/B-53 (failed to
#                                                    update ref)
#
#   Same event, two vocabularies, and which one you get depends on whether the
#   winner's push landed before or after your client decided what to send. A
#   classifier that knows only "non-fast-forward" reports the second case as a
#   call failure, which is precisely the confusion section 9.4 says is the
#   difference between a stalled queue and a silent one. Assertion 07 therefore
#   runs the client's own is_race_output over the bytes this run captured,
#   rather than over bytes anybody wrote by hand.
#
# PORTABILITY
#
#   timeout(1) is not present on macOS by default and gtimeout needs coreutils,
#   so every git and client invocation goes through run_with_timeout, a
#   background-plus-watchdog function that needs nothing but the shell. A hung
#   git cannot wedge an unattended run.
#
#   Timestamp arithmetic is split the same way: BSD date takes -v+30H and GNU
#   date takes -d '+30 hours', and ts_shift tries both.
#
#   Written for bash 3.2, which is what a stock macOS ships: no associative
#   arrays, no mapfile, no ${var^^}.
#
#   git 2.32 or newer is required, for GIT_CONFIG_GLOBAL. The fixture
#   deliberately runs with no user or system git configuration, so a global
#   core.hooksPath or push default cannot change the result and the test
#   measures the same thing on a laptop and on a runner.
#
# USAGE
#
#   bash scripts/tests/test_hub_claim.sh
#   HUB_TEST_REQUIRE_CLIENT=1 bash scripts/tests/test_hub_claim.sh   # in CI
#
#   One PASS, FAIL or SKIP line per assertion, then one summary line. Exit 0
#   when nothing failed and nothing was skipped that this run required; 1
#   otherwise.
#
# ***Retires when:*** claims stop living on git refs. At that point the claim
# protocol, HUB.md's authorization register and this test are deleted together
# rather than adapted.

set -uo pipefail

# ---------------------------------------------------------------- settings --

TEST_TIMEOUT_SECONDS="${HUB_TEST_TIMEOUT_SECONDS:-30}"
GATE_WAIT_SECONDS="${HUB_TEST_GATE_WAIT_SECONDS:-10}"
REQUIRE_CLIENT="${HUB_TEST_REQUIRE_CLIENT:-0}"

RACE_ID="B-53"        # the raced item
HANDOFF_ID="B-54"     # claim tip is a handoff, lease long expired
EXPIRED_ID="B-55"     # claim tip is an ordinary claim, lease long expired
RELEASED_ID="B-56"    # claim ref exists and its tip is a release
SELF_ID="B-57"        # claim tip is this caller's own claim, lease long expired
ABANDONED_ID="B-58"   # claim tip is another agent's claim, lease and grace both elapsed
CAPPED_ID="B-59"      # as B-58, after one reclaim inside the rolling day: the cap of 1 is spent
UNDERCAP_ID="B-60"    # as B-59, but the reclaim was 30 hours ago: outside the window

# Assertion 42 alone. The done blocker is still named in the subject's raw
# blocked_by field; the nine malformed or absent claim records use distinct refs so a
# status read does not change any ref while the assertion is comparing them.
STATUS_DONE_ID="T-41"
STATUS_BLOCKED_ID="T-42"
STATUS_NO_ACTION_ID="T-43"
STATUS_BAD_ACTION_ID="T-44"
STATUS_NO_AGENT_ID="T-45"
STATUS_NO_LEASE_ID="T-46"
STATUS_BAD_LEASE_ID="T-47"
STATUS_WRONG_ID="T-48"
STATUS_NO_RECORD_ID="T-49"
STATUS_NO_HANDOFF_BRANCH_ID="T-50"
STATUS_BAD_HANDOFF_BRANCH_ID="T-51"
STATUS_CHAT_HANDOFF_ID="T-52"
STATUS_BAD_CHAT_REASON_ID="T-53"
STATUS_EMPTY_CHAT_BRANCH_ID="T-54"

# The four hand-back items of assertions 22 and 23. Each one is held by this
# caller on a live lease, seeded straight into the locks repository rather than
# claimed through the client, so the hand-back assertions do not spend the
# fixture's concurrent-claim cap and do not depend on the claim path passing.
# Their repositories differ on exactly one fact, which is the fact the hand-back
# instruction has to turn on: what the member's `solo:` entry says. One item
# per way the entry can answer, because the client reads that entry and
# nothing else, and every answer other than `true` has to come out as shared.
SOLO_ID="D-01"        # repo metasalmon: solo: true
SHARED_ID="D-02"      # repo salmon-data-standards-workshop: solo: false
UNKEYED_ID="D-03"     # repo metasalmonpy: the entry omits solo: altogether
UNREADABLE_ID="D-04"  # repo smn-data-pkg: solo: unknown, neither true nor false
CHAT_SHARED_ID="D-05" # chat hand-back with solo: false
CHAT_UNKEYED_ID="D-06" # chat hand-back with solo: absent
CHAT_SOLO_ID="D-07"   # chat hand-back must refuse solo: true
CHAT_UNKNOWN_ID="D-08" # chat hand-back must refuse an unknown solo value

# The cap fixture is a second queue with max_concurrent_claims of 1, pointed at
# the same locks repository. It is separate because assertion 19 is the only
# thing that needs a cap of one, and lowering the main fixture's cap would
# change what every other client assertion measures.
CAP_ID_A="C-01"
CAP_ID_B="C-02"

# The refusal fixture of assertion 25. Its configuration names a real locks
# repository, which is the one condition under which HUB_LOCKS_URL stops being
# an override and becomes an error. It has to be its own queue: every other
# fixture here is aimed with that variable, so none of them can measure what
# happens when it is refused.
REFUSE_ID="E-01"

# The participation fixture of assertion 26, with its own agent token so its
# claims are counted against nobody else's concurrency cap. Two items in two
# repositories that differ on the one fact the instruction turns on.
PART_SOLO_ID="F-01"    # repo metasalmon: nobody but Brett works in it
PART_SHARED_ID="F-02"  # repo salmon-data-standards-workshop: shared
PART_TOKEN="parttest-caller"

# The stale fixture of assertions 35 to 37 and 39 (hub item B-187): a checkout
# one commit behind its origin, where that commit filed one item and closed
# another. Its own agent token, so nothing it does is counted against another
# fixture's concurrency cap.
STALE_NEW_ID="G-01"   # on origin/main only: filed after the checkout was last updated
STALE_DONE_ID="G-02"  # ready in the checkout, done on origin/main
STALE_HELD_ID="G-03"  # the same in both, and held by this fixture's token for beat and done
STALE_TOKEN="staletest-caller"

# The fixture of assertion 38: a checkout one commit behind its origin whose
# scripts/hub is a sentinel rather than a client, standing in for a checkout
# older than the check. It records that it ran, and it must never run.
PREDATES_ID="G-11"    # on origin/main only

# The fixture of assertion 40: a queue that is not in a git checkout at all.
NOGIT_ID="H-01"
NOGIT_TOKEN="nogittest-caller"

# The fixture of assertion 41: a checkout one commit behind an origin whose
# commit moved claim_ref_prefix, and a second, current checkout of the same
# origin with the old prefix edited back in place. The item is held by this
# fixture's own token under the old prefix, which is where a push from either
# checkout would go.
ROUTE_ID="R-01"
ROUTE_TOKEN="routetest-caller"
ROUTE_OLD_PREFIX="refs/heads/claim/"
ROUTE_NEW_PREFIX="refs/heads/claim-moved/"

# The fixture of assertions 50 and 51: a current checkout with a locks
# repository of its own, whose post-receive hook lands one commit on the
# checkout's origin the first time a claim on either item arrives. That is the
# moment an orchestrator's dispatch commit can land unseen: after the client
# read the item as ready, and once its claim push is in. For 50 the commit
# moves the item to claimed; for 51 it touches another file.
ORCH_ID="O-01"
ORCH_CTRL_ID="O-02"
ORCH_TOKEN="orchtest-caller"

n_pass=0
n_fail=0
n_skip=0

# ------------------------------------------------------------- reporting ----

say()  { printf '%s\n' "$*"; }
note() { printf '        %s\n' "$*"; }

pass() { n_pass=$((n_pass + 1)); printf 'PASS  %s  %s\n' "$1" "$2"; }
fail() { n_fail=$((n_fail + 1)); printf 'FAIL  %s  %s\n' "$1" "$2"; }
skip() { n_skip=$((n_skip + 1)); printf 'SKIP  %s  %s\n' "$1" "$2"; }

# assert ID DESCRIPTION STATUS   (STATUS 0 is a pass, in shell's own sense)
assert() {
  if [ "$3" = "0" ]; then pass "$1" "$2"; else fail "$1" "$2"; fi
}

die() { printf 'FATAL  %s\n' "$*" >&2; exit 1; }

# ------------------------------------------------------------- timeouts -----

# run_with_timeout SECONDS COMMAND...
# Returns the command's own status, or 124 when the watchdog killed it. 124 is
# borrowed from timeout(1) so a reader who knows that tool reads this the same
# way. Redirections belong on the call site and are inherited by the command.
run_with_timeout() {
  local secs="$1"; shift
  "$@" &
  local pid=$!
  ( sleep "$secs"; kill -9 "$pid" >/dev/null 2>&1 ) &
  local watchdog=$!
  local rc=0
  wait "$pid"; rc=$?
  # SIGKILL, not SIGTERM, and the difference is the fixture's life. The
  # watchdog is a subshell of this script, forked with `trap cleanup EXIT INT
  # TERM` in force, and a SIGTERM that reaches it before it has reset those
  # inherited traps can run cleanup INSIDE the watchdog: `rm -rf "$TMPROOT"`,
  # mid-run. Measured 2026-09-24 in a copy of this function whose watchdog
  # recorded instead of killing, over 300 calls of `true`: with SIGTERM the
  # parent's cleanup ran inside the watchdog 18 times, and twice the watchdog
  # then went on to its own kill line anyway; with SIGKILL, never. The race was
  # always here. B-187's fixtures made it bite, with about forty more short
  # git calls in setup, each a window: in the hour before this line changed the
  # suite failed in five of twenty-four runs, four of them in setup. A SIGKILL
  # cannot be trapped, so the watchdog dies where it stands, and its orphaned
  # sleep exits on its own.
  # RETIRES WHEN: this function stops forking a subshell to keep time, or the
  # script stops trapping TERM with a handler that deletes the fixture.
  kill -9 "$watchdog" >/dev/null 2>&1
  wait "$watchdog" >/dev/null 2>&1
  # A process killed by a signal reports 128 plus the signal. SIGKILL from the
  # watchdog is 137 and nothing else in this script kills the command, so 137
  # is the timeout and anything else is the command's own answer. (The kill
  # above is of the watchdog, after the command's status is already read.)
  if [ "$rc" -eq 137 ]; then return 124; fi
  return "$rc"
}

g() { run_with_timeout "$TEST_TIMEOUT_SECONDS" "$@"; }

# ------------------------------------------------------------ git helpers ---

# claim_record ID AGENT ACTION LEASE_UNTIL
# The client writes exactly these five keys, in this order, into claim.yaml.
# The fixture writes the same shape so the client can read a tip this test
# built, and so a reader comparing the two files is comparing like with like.
# If the client's write_claim_commit changes its keys, this changes with it or
# assertions 08 and 14 quietly stop testing what they name.
claim_record() {
  printf 'id: %s\nagent: %s\naction: %s\nlease_until: %s\nattempt: 1\n' "$1" "$2" "$3" "$4"
}

# mk_commit CLONE MESSAGE BODY [PARENT...]
# Built out of plumbing so nothing needs a checked-out worktree. With no PARENT
# the result is an orphan, which is the property the first claim depends on.
mk_commit() {
  local clone="$1" message="$2" body="$3"; shift 3
  local blob tree parents="" p
  blob=$(printf '%s' "$body" | git -C "$clone" hash-object -w --stdin) || return 1
  tree=$(printf '100644 blob %s\tclaim.yaml\n' "$blob" | git -C "$clone" mktree) || return 1
  for p in "$@"; do parents="$parents -p $p"; done
  # shellcheck disable=SC2086
  git -C "$clone" commit-tree "$tree" $parents -m "$message"
}

# ts_shift OFFSET_HOURS - an ISO-8601 UTC instant, offset from now. BSD date
# first, GNU date second, and a fixed literal last so the run still completes
# on a date(1) that is neither, with the assertions that depend on the offset
# failing honestly rather than the whole script dying.
ts_shift() {
  local h="$1" sign="+"
  case "$h" in -*) sign="-"; h=${h#-} ;; +*) h=${h#+} ;; esac
  date -u -v"${sign}${h}H" +%Y-%m-%dT%H:%M:%SZ 2>/dev/null && return 0
  date -u -d "${sign}${h} hours" +%Y-%m-%dT%H:%M:%SZ 2>/dev/null && return 0
  printf '2000-01-01T00:00:00Z\n'
}

# push_ref CLONE COMMIT REF OUTFILE -> git's exit status
push_ref() { g git -C "$1" push origin "$2:$3" >"$4" 2>&1; }

# is_ref_rejection FILE
# True when git refused to move the ref, as opposed to failing to reach the
# remote at all. The vocabulary mirrors the client's is_race_output; assertion
# 07 is what keeps the two honest, by running the client's copy over the same
# bytes. Change one and assertion 07 tells you about the other.
is_ref_rejection() {
  grep -Eq '\[rejected\]|\[remote rejected\]' "$1" || return 1
  grep -Eq 'non-fast-forward|fetch first|stale info|cannot lock ref|failed to update ref' "$1"
}

# tip_value REF KEY - one field from the claim.yaml at a ref in the locks
# repository, read the way the client reads it. Assertions 17 and 18 are about
# what the client wrote, so they read the record rather than the client's own
# report of it.
tip_value() {
  git -C "$LOCKS" show "$1:claim.yaml" 2>/dev/null | awk -v k="$2" '
    index($0, k ":") == 1 {
      v = substr($0, length(k) + 2); sub(/^[ \t]+/, "", v); sub(/[ \t]+$/, "", v); print v; exit
    }'
}

# handback_output ID LEASE_UNTIL - the client's own hand-back report, on stdout.
#
# Seeds a live claim held by this caller straight into the locks repository and
# then hands it back. Seeded rather than claimed through the client so that
# assertions 22 and 23 measure only the report: three claims through `hub claim`
# would spend the fixture's concurrent-claim cap, and a cap refusal would look
# like a hand-back that printed nothing.
handback_output() {
  local id="$1" lease="$2" ref="refs/heads/claim/$1" seed
  seed=$(mk_commit "$CLONE_A" "claim $id by $HUB_AGENT_TOKEN" \
          "$(claim_record "$id" "$HUB_AGENT_TOKEN" claim "$lease")")
  push_ref "$CLONE_A" "$seed" "$ref" "$TMPROOT/handback.$id.push"
  hub done "$id" --branch "agent/$id/$HUB_AGENT_TOKEN" >"$TMPROOT/handback.$id.out" 2>&1
  cat "$TMPROOT/handback.$id.out"
}

is_transport_failure() {
  grep -Eq 'does not appear to be a git repository|Could not read from remote|Authentication failed|repository .* not found|unable to access' "$1"
}

# lock_scenario NAME HOLDER_PID OLD - one claim-lock scenario for assertions
# 28 and 29. Stands up a lock directory that records HOLDER_PID as its holder,
# dated to 2020 when OLD is yes, then runs the client's own cap_lock_acquire
# against it with a two second wait. Writes "rc=N exists=yes|no holder=PID"
# to $TMPROOT/lock.NAME.out, after whatever the client said on the way. Runs
# in a subshell with the client sourced as a library, for the reasons stated
# at the assertions; the lock the subshell may end up holding is released by
# the client's own exit trap when the subshell ends.
lock_scenario() {
  local name="$1" holder="$2" old="$3"
  ( export HUB_CACHE_DIR="$TMPROOT/lock-cache-$name"
    HUB_LIB=1
    . "$SOURCE_CLIENT" || exit 99
    CAP_LOCK_WAIT_SECONDS=2
    mkdir -p "$CACHE_DIR"
    dg=$(key_digest "lock-test-$name") || exit 99
    d="$CACHE_DIR/cap-$dg.lock"
    mkdir -p "$d"
    [ -n "$holder" ] && printf '%s\n' "$holder" > "$d/pid"
    [ "$old" = "yes" ] && touch -t 202001010000 "$d"
    cap_lock_acquire "lock-test-$name"; rc=$?
    printf 'rc=%s exists=%s holder=%s\n' "$rc" \
      "$([ -d "$d" ] && echo yes || echo no)" "$(cat "$d/pid" 2>/dev/null)"
  ) >"$TMPROOT/lock.$name.out" 2>&1
}

# lock_racer TAG ROUND_DIR - one of the two waiters of assertion 32. Sources
# the client, says it is ready, waits on the gate, takes the lock, holds it for
# 50 ms with a marker file down, and records whether the other waiter's marker
# was there at any point while its own was: that is the overlap the assertion
# counts, and it needs no clock. Writes "rc=N overlap=0|1" to ROUND_DIR/result.TAG.
#
# The 20 ms in waiter b's warn is the reviewer's hook, kept test-side so it
# exists for the client that had the defect as well as the one that does not:
# in that client the "breaking" message sat between deciding a holder was dead
# and renaming the lock, and 20 ms there, in one waiter only, is the head
# start the other needs to move the lock, re-take it and record itself before
# the delayed one renames the live lock away. It is about what the ps fork in
# pid_alive costs for a dead pid, and it took the race from 2 of 30 rounds to
# every round. Delaying both waiters leaves their relative timing alone and
# measures nothing, which is how the first version of this hook was found to
# be wrong. In the fixed client nothing is decided outside the break lock, so
# the delay changes nothing there. RETIRES WHEN: the break lock retires, with
# the mutex.
lock_racer() {
  local tag="$1" round="$2"
  ( export HUB_CACHE_DIR="$round/cache"
    HUB_LIB=1
    . "$SOURCE_CLIENT" || exit 99
    CAP_LOCK_WAIT_SECONDS=5
    warn() { [ "$tag" = "b" ] && sleep 0.02; command printf '%s: %s\n' "$PROG" "$*" >&2; }
    : >"$round/cready.$tag"
    deadline=$((SECONDS + GATE_WAIT_SECONDS))
    while [ ! -e "$GATE" ] && [ "$SECONDS" -lt "$deadline" ]; do :; done
    cap_lock_acquire "lock-race"; rc=$?
    overlap=0
    if [ "$rc" = "0" ]; then
      : >"$round/inside.$tag"
      [ "$(ls "$round" | grep -c '^inside\.')" -gt 1 ] && overlap=1
      sleep 0.05
      [ "$(ls "$round" | grep -c '^inside\.')" -gt 1 ] && overlap=1
      rm -f "$round/inside.$tag"
      cap_lock_release
    fi
    printf 'rc=%s overlap=%s\n' "$rc" "$overlap" >"$round/result.$tag"
  ) >"$round/racer.$tag.out" 2>&1
}

# lock_refused_scenario - assertion 34's waiter: a dead-pid lock whose rename
# the cache directory refuses, done by overriding mv rather than by chmod,
# because chmod does nothing to root and this file runs as root in some
# containers. Run under run_with_timeout by the caller, because the client
# that had the defect never returns from this.
lock_refused_scenario() {
  ( export HUB_CACHE_DIR="$TMPROOT/lock-cache-refused"
    HUB_LIB=1
    . "$SOURCE_CLIENT" || exit 99
    CAP_LOCK_WAIT_SECONDS=2
    mkdir -p "$CACHE_DIR"
    dg=$(key_digest "lock-test-refused") || exit 99
    d="$CACHE_DIR/cap-$dg.lock"
    mkdir -p "$d"; printf '%s\n' "$dead_pid" > "$d/pid"
    mv() { return 1; }
    cap_lock_acquire "lock-test-refused"; rc=$?
    unset -f mv
    printf 'rc=%s exists=%s holder=%s\n' "$rc" \
      "$([ -d "$d" ] && echo yes || echo no)" "$(cat "$d/pid" 2>/dev/null)"
  )
}

# lock_liar_scenario NAME HOLDER_PID WHICH - one scenario of assertion 49.
# Stands up a claim lock that records HOLDER_PID, and for WHICH=break a break
# lock beside it as well, then runs the client's own cap_lock_acquire with a
# two second wait and with mkdir replaced, for the one path WHICH names, by a
# mkdir that makes the directory if it can and reports success either way. A
# real one does that only when it loses a race microseconds wide (the Rust
# coreutils mkdir up to 0.10.0, hub item B-445); saying it every time makes the
# scenario deterministic. Writes "rc=N exists=yes|no holder=PID" to
# $TMPROOT/lock.liar-NAME.out, after whatever the client said on the way.
lock_liar_scenario() {
  local name="$1" holder="$2" which="$3"
  ( export HUB_CACHE_DIR="$TMPROOT/lock-cache-liar-$name"
    HUB_LIB=1
    . "$SOURCE_CLIENT" || exit 99
    CAP_LOCK_WAIT_SECONDS=2
    mkdir -p "$CACHE_DIR"
    dg=$(key_digest "lock-test-liar-$name") || exit 99
    d="$CACHE_DIR/cap-$dg.lock"
    mkdir -p "$d"; printf '%s\n' "$holder" > "$d/pid"
    [ "$which" = "break" ] && : >"$d.break"
    mkdir() {
      case "$which:${1:-}" in
        lock:"$d"|break:"$d.break") command mkdir "$@" 2>/dev/null; return 0 ;;
      esac
      command mkdir "$@"
    }
    cap_lock_acquire "lock-test-liar-$name"; rc=$?
    unset -f mkdir
    printf 'rc=%s exists=%s holder=%s\n' "$rc" \
      "$([ -d "$d" ] && echo yes || echo no)" "$(cat "$d/pid" 2>/dev/null)"
  ) >"$TMPROOT/lock.liar-$name.out" 2>&1
}

# --------------------------------------------------------------- fixture ----

REPO_ROOT=$(cd "$(dirname "$0")/../.." && pwd) || die "cannot locate the repository root"
SOURCE_CLIENT="${HUB_CLIENT:-$REPO_ROOT/scripts/hub}"

TMPROOT=""
LOCKS=""
CLONE_A=""
CLONE_B=""
FIXTURE_REPO=""
CLIENT=""
CAP_REPO=""
CAP_CLIENT=""
CAP_CACHE=""
REFUSE_REPO=""
REFUSE_CLIENT=""
REFUSE_CACHE=""
PART_REPO=""
PART_CLIENT=""
PART_CACHE=""
STALE_REPO=""
STALE_CLIENT=""
STALE_CACHE=""
PREDATES_REPO=""
PREDATES_MARKER=""
NOGIT_REPO=""
NOGIT_CLIENT=""
NOGIT_CACHE=""
ROUTE_REPO=""
ROUTE_CLIENT=""
ROUTE_EDITED=""
ROUTE_CACHE=""
CLIENT_PRESENT=0
CLIENT_USABLE=0
CLIENT_SKIP_REASON="scripts/hub does not exist yet (migration step 2)"
EX_RACE=4
EX_FAIL=3

REPO_HEAD_BEFORE=""
REPO_STATUS_BEFORE=""
REPO_REFS_BEFORE=""

fingerprint_repo() {
  # Three read-only facts about the real repository: where HEAD points, what
  # the working tree looks like, and every ref. Compared again at the end, they
  # are the evidence that this test wrote nothing here, rather than the
  # intention that it would not.
  REPO_HEAD_BEFORE=$(git -C "$REPO_ROOT" rev-parse HEAD 2>/dev/null)
  REPO_STATUS_BEFORE=$(git -C "$REPO_ROOT" status --porcelain 2>/dev/null)
  REPO_REFS_BEFORE=$(git -C "$REPO_ROOT" for-each-ref --format='%(refname) %(objectname)' 2>/dev/null)
}

cleanup() {
  local stray
  stray=$(jobs -p 2>/dev/null)
  if [ -n "$stray" ]; then kill $stray >/dev/null 2>&1; fi
  if [ -n "$TMPROOT" ] && [ -d "$TMPROOT" ]; then
    case "$TMPROOT" in
      "$REPO_ROOT"|"$REPO_ROOT"/*)
        printf 'FATAL  refusing to remove %s: it is inside the repository\n' "$TMPROOT" >&2 ;;
      *)
        rm -rf "$TMPROOT" ;;
    esac
  fi
}
trap cleanup EXIT INT TERM

# make_checkout DIR - makes a fixture queue a git checkout of its own, with a
# bare `origin` beside it whose default branch is exactly that checkout's HEAD.
#
# Since hub item B-187 the client asks origin, before it reads any item file,
# whether the checkout it sits in contains origin's default branch, and a claim
# refuses from anything it cannot compare with origin. Until then every fixture
# here was a plain directory, which the client never looked at twice. So every
# fixture queue is a real checkout, current with a real origin, and each
# assertion that measures something else still measures it: a fixture that
# could not be compared would have turned every claim below into a refusal
# about the fixture. The origin is a bare repository next to the fixture, under
# $TMPROOT, so the client's ls-remote and fetch reach nothing else and the run
# stays offline.
#
# RETIRES WHEN: the client stops reading the queue from a working tree, which
# retires the question that makes a fixture need an origin.
make_checkout() {
  local dir="$1"
  g git -C "$dir" init -q --initial-branch=main >/dev/null 2>&1 || return 1
  g git -C "$dir" add -A >/dev/null 2>&1 || return 1
  g git -C "$dir" commit -q -m "fixture queue" >/dev/null 2>&1 || return 1
  g git clone -q --bare "$dir" "$dir.origin.git" >/dev/null 2>&1 || return 1
  g git -C "$dir" remote add origin "$dir.origin.git" >/dev/null 2>&1 || return 1
}

# advance_origin DIR MESSAGE EDIT_FUNCTION - lands one commit on DIR's origin
# that DIR does not have, which is the whole of what makes a checkout stale.
# The commit is made in a scratch clone of the origin, by EDIT_FUNCTION run with
# that clone's path as its only argument, and pushed; DIR is left alone.
advance_origin() {
  local dir="$1" message="$2" edit="$3" up="$1.upstream"
  g git clone -q "$dir.origin.git" "$up" >/dev/null 2>&1 || return 1
  "$edit" "$up" || return 1
  g git -C "$up" add -A >/dev/null 2>&1 || return 1
  g git -C "$up" commit -q -m "$message" >/dev/null 2>&1 || return 1
  g git -C "$up" push -q origin main >/dev/null 2>&1 || return 1
}

# chat_authority_case SCENARIO EXPECTATION - one independent queue origin,
# locks repository and held ref. Local changes never reach another scenario's
# origin or the main fixture, and the source repository is read-only.
# RETIRES WHEN: chat handoffs stop depending on the canonical item's member
# participation, at which point these origin-versus-local controls retire.
chat_authority_case() {
  local scenario="$1" expected="$2" dir="$TMPROOT/chat-authority-$1"
  local locks="$dir.locks.git" cache="$dir.cache" out="$dir.out"
  local id="$CHAT_SOLO_ID" changed="" ref seed tip rc bad=0 body
  g git clone -q "$FIXTURE_REPO.origin.git" "$dir" >"$out" 2>&1 || return 1
  # Each case needs its own origin: committing the solo:no control or a local
  # ahead commit must not stale the existing legitimate shared-member cases.
  g git clone -q --bare "$dir" "$dir.origin.git" >>"$out" 2>&1 || return 1
  g git -C "$dir" remote set-url origin "$dir.origin.git" || return 1
  g git init --bare -q --initial-branch=main "$locks" >>"$out" 2>&1 || return 1

  case $scenario in
    config-*|branch-config)
      changed=queue/config.yaml
      sed 's/solo: true/solo: false/' "$dir/$changed" >"$dir/edit.tmp"
      mv "$dir/edit.tmp" "$dir/$changed" ;;
    item-*|branch-item)
      case $scenario in
        item-untracked|item-local-commit)
          id=D-09
          changed="queue/items/$id.yaml"
          write_fixture_item "$dir/queue/items" "$id" salmon-data-standards-workshop ;;
        *)
          changed="queue/items/$id.yaml"
          sed 's/^repo: metasalmon$/repo: salmon-data-standards-workshop/' \
            "$dir/$changed" >"$dir/edit.tmp"
          mv "$dir/edit.tmp" "$dir/$changed" ;;
      esac ;;
    solo-no)
      changed=queue/config.yaml
      sed 's/solo: true/solo: no/' "$dir/$changed" >"$dir/edit.tmp"
      mv "$dir/edit.tmp" "$dir/$changed" ;;
    shared-working-solo)
      id="$CHAT_SHARED_ID"
      changed=queue/config.yaml
      sed 's/solo: false/solo: true/' "$dir/$changed" >"$dir/edit.tmp"
      mv "$dir/edit.tmp" "$dir/$changed" ;;
    shared-working-item)
      id="$CHAT_SHARED_ID"
      changed="queue/items/$id.yaml"
      sed 's/^repo: salmon-data-standards-workshop$/repo: metasalmon/' \
        "$dir/$changed" >"$dir/edit.tmp"
      mv "$dir/edit.tmp" "$dir/$changed" ;;
    unrelated-dirt)
      id="$CHAT_SHARED_ID"
      printf 'Unrelated local fixture note.\n' >"$dir/local-note.txt" ;;
    *) note "unknown chat authority scenario: $scenario"; return 1 ;;
  esac

  case $scenario in
    *-staged|*-ahead|item-local-commit|solo-no|branch-item|shared-working-item)
      g git -C "$dir" add -- "$changed" || return 1 ;;
  esac
  case $scenario in
    *-ahead|item-local-commit|solo-no)
      g git -C "$dir" commit -q -m "fixture $scenario" || return 1 ;;
  esac
  if [ "$scenario" = "solo-no" ]; then
    # Unlike the spoof cases, no is committed to this case's authoritative
    # origin; it must still be refused because the grant says false or absent.
    g git -C "$dir" push -q origin main || return 1
  fi
  g git -C "$dir" merge-base --is-ancestor \
    "$(git -C "$dir.origin.git" rev-parse main)" HEAD || return 1

  ref="refs/heads/claim/$id"
  seed=$(mk_commit "$CLONE_A" "claim $scenario" \
          "$(claim_record "$id" "$HUB_AGENT_TOKEN" claim "$(ts_shift +30)")") || return 1
  g git -C "$CLONE_A" push "$locks" "$seed:$ref" >>"$out" 2>&1 || return 1
  if [ "$expected" = "branch" ]; then
    ( HUB_LOCKS_URL="$locks" fixture_hub "$dir/scripts/hub" "$cache" \
        "$HUB_AGENT_TOKEN" done "$id" --branch "agent/$id/$HUB_AGENT_TOKEN" ) >"$out" 2>&1
  else
    ( HUB_LOCKS_URL="$locks" fixture_hub "$dir/scripts/hub" "$cache" \
        "$HUB_AGENT_TOKEN" done "$id" --chat ) >"$out" 2>&1
  fi
  rc=$?
  tip=$(git -C "$locks" rev-parse "$ref" 2>/dev/null)
  if [ "$expected" = "refuse" ]; then
    [ "$rc" = "$EX_FAIL" ] || bad=1
    [ "$tip" = "$seed" ] || bad=1
    case $scenario in
      item-untracked|item-local-commit)
        grep -Eiq 'cannot read .+ on origin/|(origin|canonical|authoritative).*(absent|missing|not.*(exist|found))|(absent|missing|not.*(exist|found)).*(origin|canonical|authoritative)' "$out" || bad=1 ;;
      *) grep -Fq 'solo is false or absent' "$out" || bad=1 ;;
    esac
  else
    [ "$rc" = "0" ] || bad=1
    [ "$tip" != "$seed" ] || bad=1
    [ "$(git -C "$locks" rev-parse "$ref^" 2>/dev/null)" = "$seed" ] || bad=1
    body=$(git -C "$locks" show "$ref:claim.yaml" 2>/dev/null)
    printf '%s\n' "$body" | grep -Fxq 'action: handoff' || bad=1
    if [ "$expected" = "branch" ]; then
      printf '%s\n' "$body" | grep -Fxq "branch: agent/$id/$HUB_AGENT_TOKEN" || bad=1
    else
      printf '%s\n' "$body" | grep -Fxq 'reason: hand-back in chat' || bad=1
      printf '%s\n' "$body" | grep -q '^branch:' && bad=1
    fi
  fi
  if [ "$bad" != "0" ]; then
    note "$scenario: rc=$rc ref_changed=$([ "$tip" != "$seed" ] && echo yes || echo no)"
    note "$(tail -n 3 "$out" | tr '\n' ' ')"
  fi
  return "$bad"
}

require_git_version() {
  local v major minor
  v=$(git --version 2>/dev/null | awk '{print $3}')
  major=$(printf '%s' "$v" | cut -d. -f1)
  minor=$(printf '%s' "$v" | cut -d. -f2)
  case "$major$minor" in ''|*[!0-9]*) die "cannot parse the git version from '$v'" ;; esac
  if [ "$major" -lt 2 ] || { [ "$major" -eq 2 ] && [ "$minor" -lt 32 ]; }; then
    die "git 2.32 or newer is required for GIT_CONFIG_GLOBAL; found $v"
  fi
}

write_fixture_queue() {
  # The client derives its queue directory from its own location, so the
  # fixture gets its own copy of the client beside its own queue. The test
  # therefore never depends on the real queue's contents, which other work
  # changes daily, and never writes into it.
  local items="$FIXTURE_REPO/queue/items"
  mkdir -p "$items" "$FIXTURE_REPO/scripts"
  cp -p "$SOURCE_CLIENT" "$CLIENT" 2>/dev/null || cp "$SOURCE_CLIENT" "$CLIENT"

  cat >"$FIXTURE_REPO/queue/config.yaml" <<'YAML'
# Fixture configuration for the hub claim race test. Not the real queue.
# locks_repo is deliberately a placeholder: the test passes HUB_LOCKS_URL,
# which the client documents as the override for exactly this run, and a
# fixture that carried a plausible remote could send a stray push somewhere
# real if the override were ever dropped.
#
# Every operating constant the client reads has to be here. A key the client
# requires and the fixture omits makes `hub doctor` fail against the fixture,
# which turns every client assertion into a SKIP with a configuration message
# rather than a measurement -- and a skipped assertion is a thing this file
# claims to check and does not. Measured 2026-09-09: the client grew
# `max_reclaims_per_item_per_day`, this fixture did not, and assertions 08, 09,
# 14 and 15 went quiet. `assert_fixture_config_is_complete` below is what turns
# the next one into a failure instead.
locks_repo: PLACEHOLDER-race-test-fixture
claim_ref_prefix: refs/heads/claim/
lease_hours_interactive: 4
lease_hours_batch: 12
heartbeat_minutes: 30
reclaim_grace_minutes: 60
max_concurrent_claims: 2
max_reclaims_per_item_per_day: 1
# Four members, because assertions 22 and 23 are about how the hand-back
# instruction differs between them, and the only thing it may differ on is
# the `solo:` entry. One member per answer that entry can give: true, false,
# absent, and a value that is neither. The last two are deliberate defects of
# the kind `hub_queue.py lint` fails on in the real queue, and they are here
# because the client has to read them as shared without any lint having run.
# Until 2026-09-10 the client answered an absent or unreadable entry from a
# hard-coded list of the solo members, and metasalmonpy and smn-data-pkg were
# both on it, which is why those two are the members that carry the defects.
# RETIRES WHEN: the grant stops being scoped by participation, which retires
# member_solo_for_repo in the client and assertions 22, 23 and 26 with it.
members:
  - repo: metasalmon
    org: salmon-data-mobilization
    forge: github
    solo: true
  - repo: salmon-data-standards-workshop
    org: salmon-data-mobilization
    forge: github
    solo: false
  - repo: metasalmonpy
    org: salmon-data-mobilization
    forge: github
  - repo: smn-data-pkg
    org: salmon-data-mobilization
    forge: github
    solo: unknown
YAML

  local id
  for id in "$RACE_ID" "$HANDOFF_ID" "$EXPIRED_ID" "$RELEASED_ID" "$SELF_ID" \
            "$ABANDONED_ID" "$CAPPED_ID" "$UNDERCAP_ID"; do
    cat >"$items/$id.yaml" <<YAML
id: $id
kind: defect
title: Fixture item for the hub claim race test
state: ready
claimable: true
repo: metasalmon
blocked_by: []
legacy: '#${id#B-}'
evidence: backlog.md
retires_when: The race test stops needing a fixture item, which is when claims stop living on git refs.
YAML
  done

  cat >"$items/$STATUS_DONE_ID.yaml" <<YAML
id: $STATUS_DONE_ID
kind: defect
title: Completed blocker for the status fixture
state: done
claimable: false
repo: metasalmon
blocked_by: []
evidence: backlog.md
retires_when: Status no longer needs the completed blocker fixture.
YAML
  cat >"$items/$STATUS_BLOCKED_ID.yaml" <<YAML
id: $STATUS_BLOCKED_ID
kind: defect
title: Status fixture with a resolved blocker
state: ready
claimable: true
repo: metasalmon
blocked_by: [$STATUS_DONE_ID]
evidence: backlog.md
retires_when: Status no longer needs the raw blocked-by fixture.
YAML
  for id in "$STATUS_NO_ACTION_ID" "$STATUS_BAD_ACTION_ID" "$STATUS_NO_AGENT_ID" \
            "$STATUS_NO_LEASE_ID" "$STATUS_BAD_LEASE_ID" "$STATUS_WRONG_ID" \
            "$STATUS_NO_RECORD_ID" "$STATUS_NO_HANDOFF_BRANCH_ID" "$STATUS_BAD_HANDOFF_BRANCH_ID" \
            "$STATUS_CHAT_HANDOFF_ID" "$STATUS_BAD_CHAT_REASON_ID" "$STATUS_EMPTY_CHAT_BRANCH_ID"; do
    write_fixture_item "$items" "$id" metasalmon
  done

  # The hand-back items. One per repository, because the repository is the
  # whole variable under test.
  write_fixture_item "$items" "$SOLO_ID" metasalmon
  write_fixture_item "$items" "$SHARED_ID" salmon-data-standards-workshop
  write_fixture_item "$items" "$UNKEYED_ID" metasalmonpy
  write_fixture_item "$items" "$UNREADABLE_ID" smn-data-pkg
  write_fixture_item "$items" "$CHAT_SHARED_ID" salmon-data-standards-workshop
  write_fixture_item "$items" "$CHAT_UNKEYED_ID" metasalmonpy
  write_fixture_item "$items" "$CHAT_SOLO_ID" metasalmon
  write_fixture_item "$items" "$CHAT_UNKNOWN_ID" smn-data-pkg
}

# write_fixture_item ITEMS_DIR ID REPO
write_fixture_item() {
  cat >"$1/$2.yaml" <<YAML
id: $2
kind: defect
title: Fixture item for the hand-back instruction assertions
state: ready
claimable: true
repo: $3
blocked_by: []
evidence: backlog.md
retires_when: The hand-back instruction stops depending on who else works in the item's repository.
YAML
}

# The second queue, for assertion 19 only. Same client, same locks repository,
# its own configuration with a cap of one and its own two items, so the cap can
# be raced without changing what any other assertion measures.
#
# RETIRES WHEN: the cap stops being a local precheck, which is when it moves
# into the locks repository as a ref a claim has to fast-forward. Then git
# arbitrates it and 19 is replaced by a ref assertion rather than kept.
write_cap_fixture() {
  local items="$CAP_REPO/queue/items" id
  mkdir -p "$items" "$CAP_REPO/scripts"
  cp -p "$SOURCE_CLIENT" "$CAP_CLIENT" 2>/dev/null || cp "$SOURCE_CLIENT" "$CAP_CLIENT"

  cat >"$CAP_REPO/queue/config.yaml" <<'YAML'
# Fixture configuration for the concurrent-claim cap assertion. Not the real
# queue. locks_repo is a placeholder for the same reason it is in the main
# fixture: the test passes HUB_LOCKS_URL and a plausible remote here could send
# a stray push somewhere real if the override were ever dropped.
locks_repo: PLACEHOLDER-cap-test-fixture
claim_ref_prefix: refs/heads/claim/
lease_hours_interactive: 4
lease_hours_batch: 12
heartbeat_minutes: 30
reclaim_grace_minutes: 60
max_concurrent_claims: 1
max_reclaims_per_item_per_day: 1
members:
  - repo: metasalmon
    org: salmon-data-mobilization
    forge: github
YAML

  for id in "$CAP_ID_A" "$CAP_ID_B"; do
    cat >"$items/$id.yaml" <<YAML
id: $id
kind: defect
title: Fixture item for the concurrent-claim cap assertion
state: ready
claimable: true
repo: metasalmon
blocked_by: []
evidence: backlog.md
retires_when: The cap stops being checked by this client.
YAML
  done
}

# The refusal fixture, for assertion 25 only.
#
# Its locks_repo is a REAL org/repo pair rather than a placeholder, and that is
# the whole point: HUB_LOCKS_URL is honoured only while locks_repo is still a
# placeholder, and this is the only queue here that is past that line. The
# value is the real hub locks repository, spelled as `org/repo` so the client
# never resolves it to anything it could reach even if the refusal failed --
# and the assertion checks the throwaway locks repository afterwards to prove
# nothing was written anywhere at all.
#
# RETIRES WHEN: the placeholder branch is deleted from resolve_locks_url, which
# is when HUB_LOCKS_URL stops existing. Then this fixture and assertion 25 go
# with it, because there is no longer an override to refuse.
write_refuse_fixture() {
  local items="$REFUSE_REPO/queue/items"
  mkdir -p "$items" "$REFUSE_REPO/scripts"
  cp -p "$SOURCE_CLIENT" "$REFUSE_CLIENT" 2>/dev/null || cp "$SOURCE_CLIENT" "$REFUSE_CLIENT"

  cat >"$REFUSE_REPO/queue/config.yaml" <<'YAML'
# Fixture configuration for the HUB_LOCKS_URL refusal assertion. Not the real
# queue, but locks_repo is deliberately the real value: the refusal only fires
# once locks_repo is no longer a placeholder, so a placeholder here would test
# nothing.
locks_repo: salmon-data-mobilization/hub-locks
claim_ref_prefix: refs/heads/claim/
lease_hours_interactive: 4
lease_hours_batch: 12
heartbeat_minutes: 30
reclaim_grace_minutes: 60
max_concurrent_claims: 2
max_reclaims_per_item_per_day: 1
members:
  - repo: metasalmon
    org: salmon-data-mobilization
    forge: github
YAML

  cat >"$items/$REFUSE_ID.yaml" <<YAML
id: $REFUSE_ID
kind: defect
title: Fixture item for the HUB_LOCKS_URL refusal assertion
state: ready
claimable: true
repo: metasalmon
blocked_by: []
evidence: backlog.md
retires_when: HUB_LOCKS_URL stops being read by this client.
YAML
}

# The participation fixture, for assertion 26 only.
#
# Its own queue and its own agent token, because the assertion claims two items
# for real and every other fixture's concurrent-claim accounting is already
# spoken for by assertions 19, 22 and 23. Two items, in two repositories that
# differ on exactly one fact: who else has ever contributed to them.
#
# RETIRES WHEN: the grant stops being scoped by participation, which is the
# same condition that retires member_solo_for_repo in the client.
write_participation_fixture() {
  local items="$PART_REPO/queue/items"
  mkdir -p "$items" "$PART_REPO/scripts"
  cp -p "$SOURCE_CLIENT" "$PART_CLIENT" 2>/dev/null || cp "$SOURCE_CLIENT" "$PART_CLIENT"

  cat >"$PART_REPO/queue/config.yaml" <<'YAML'
# Fixture configuration for the claim-time participation assertion. Not the
# real queue. locks_repo is a placeholder for the same reason as the main
# fixture: the test passes HUB_LOCKS_URL, and a plausible remote here could
# send a stray push somewhere real if the override were ever dropped.
#
# Both members state `solo:`, which is the real queue's shape since
# 2026-09-10 and the only source the client reads. Until that day neither
# stated it and the client answered from a hard-coded list instead; that list
# is gone, and an entry that omits the key now reads as shared, which
# assertion 23 measures.
locks_repo: PLACEHOLDER-participation-test-fixture
claim_ref_prefix: refs/heads/claim/
lease_hours_interactive: 4
lease_hours_batch: 12
heartbeat_minutes: 30
reclaim_grace_minutes: 60
max_concurrent_claims: 2
max_reclaims_per_item_per_day: 1
members:
  - repo: metasalmon
    org: salmon-data-mobilization
    forge: github
    solo: true
  - repo: salmon-data-standards-workshop
    org: salmon-data-mobilization
    forge: github
    solo: false
YAML

  write_fixture_item "$items" "$PART_SOLO_ID" metasalmon
  write_fixture_item "$items" "$PART_SHARED_ID" salmon-data-standards-workshop
}

# write_queue_config DIR LABEL - the configuration the three B-187 fixtures
# share: a placeholder locks_repo for the reason the main fixture gives, and
# one solo member, because the item's repository is not what they measure.
write_queue_config() {
  cat >"$1/queue/config.yaml" <<YAML
# Fixture configuration for $2. Not the real queue. locks_repo is a
# placeholder for the same reason as the main fixture: the test passes
# HUB_LOCKS_URL, and a plausible remote here could send a stray push somewhere
# real if the override were ever dropped.
locks_repo: PLACEHOLDER-$2
claim_ref_prefix: refs/heads/claim/
lease_hours_interactive: 4
lease_hours_batch: 12
heartbeat_minutes: 30
reclaim_grace_minutes: 60
max_concurrent_claims: 2
max_reclaims_per_item_per_day: 1
members:
  - repo: metasalmon
    org: salmon-data-mobilization
    forge: github
    solo: true
YAML
}

# write_stale_item ITEMS_DIR ID STATE
write_stale_item() {
  cat >"$1/$2.yaml" <<YAML
id: $2
kind: defect
title: Fixture item for the stale-checkout assertions
state: $3
claimable: true
repo: metasalmon
blocked_by: []
evidence: backlog.md
retires_when: The client stops reading the queue from a working tree.
YAML
}

# The stale fixture, for assertions 35 to 37 and 39 (hub item B-187).
#
# A checkout one commit behind its origin, which is the 2026-09-16 shape at the
# smallest distance that has it: the commit it lacks filed one item and closed
# another. So it holds three answers that are true of the tree and false of the
# queue, one per way a stale tree misleads -- an item it has never heard of
# (the reported defect), an item it still reads as ready that origin has closed
# (a claim that should not be made), and an item that is the same on both sides
# (which beat and done must go on serving). The client in it is the client
# under test, so the only thing wrong with this checkout is its distance.
#
# RETIRES WHEN: the client stops reading the queue from a working tree, with
# assertions 35 to 37 and 39.
stale_fixture_advance() { # upstream clone -> the commit the checkout lacks
  write_stale_item "$1/queue/items" "$STALE_NEW_ID" ready
  write_stale_item "$1/queue/items" "$STALE_DONE_ID" done
}
write_stale_fixture() {
  local items="$STALE_REPO/queue/items"
  mkdir -p "$items" "$STALE_REPO/scripts"
  cp -p "$SOURCE_CLIENT" "$STALE_CLIENT" 2>/dev/null || cp "$SOURCE_CLIENT" "$STALE_CLIENT"
  write_queue_config "$STALE_REPO" stale-checkout-test-fixture
  write_stale_item "$items" "$STALE_DONE_ID" ready
  write_stale_item "$items" "$STALE_HELD_ID" ready
  make_checkout "$STALE_REPO" || return 1
  advance_origin "$STALE_REPO" "file $STALE_NEW_ID and close $STALE_DONE_ID" stale_fixture_advance
}

# The fixture of assertion 38: a checkout one commit behind its origin whose
# scripts/hub is not a client at all but a sentinel, standing in for a
# checkout older than the check -- the 2026-09-16 primary checkout, whose
# client had never heard the question. `hub fresh` is asked about it by the
# client under test from another checkout, and has to answer from git and
# origin alone. If anything runs the sentinel, it leaves a marker file, and 38
# fails on the marker whatever else was printed.
#
# RETIRES WHEN: `hub fresh` retires, with the client's reading of the queue
# from a working tree.
# The checkout's queue/items is empty, and git does not carry an empty
# directory, so the clone the commit is made in has to create it.
predates_fixture_advance() {
  mkdir -p "$1/queue/items" && write_stale_item "$1/queue/items" "$PREDATES_ID" ready
}
write_predates_fixture() {
  mkdir -p "$PREDATES_REPO/queue/items" "$PREDATES_REPO/scripts"
  cat >"$PREDATES_REPO/scripts/hub" <<SENTINEL
#!/bin/sh
# A stand-in for a client older than the freshness check. It must never run.
: >"$PREDATES_MARKER"
exit 97
SENTINEL
  chmod +x "$PREDATES_REPO/scripts/hub"
  write_queue_config "$PREDATES_REPO" predates-test-fixture
  make_checkout "$PREDATES_REPO" || return 1
  advance_origin "$PREDATES_REPO" "file $PREDATES_ID" predates_fixture_advance
}

# The fixture of assertion 40: a queue in a plain directory, as every fixture
# here was until B-187. There is nothing to compare it with, so whether it is
# the queue cannot be told, and the two answers to that differ by command.
#
# RETIRES WHEN: the client stops reading the queue from a working tree.
write_nogit_fixture() {
  mkdir -p "$NOGIT_REPO/queue/items" "$NOGIT_REPO/scripts"
  cp -p "$SOURCE_CLIENT" "$NOGIT_CLIENT" 2>/dev/null || cp "$SOURCE_CLIENT" "$NOGIT_CLIENT"
  write_queue_config "$NOGIT_REPO" not-a-checkout-test-fixture
  write_stale_item "$NOGIT_REPO/queue/items" "$NOGIT_ID" ready
}

# The fixture of assertion 41, from Codex's first review of pull request 156:
# beat, release and done go ahead from a stale checkout on purpose, and before
# this they also took their push target from it, so a checkout whose routing
# origin had since changed pushed where the queue no longer looks. Two
# checkouts of one origin, whose one commit moved claim_ref_prefix: the first
# is behind that commit, the second contains it and has the old prefix edited
# back in by hand, because the routing check is not a staleness check and a
# current checkout edited in place is the case that shows it.
#
# RETIRES WHEN: the client reads its configuration from origin's default branch
# rather than from a working tree, which retires require_routing with it.
route_fixture_advance() {
  sed "s#^claim_ref_prefix: .*#claim_ref_prefix: $ROUTE_NEW_PREFIX#" \
    "$1/queue/config.yaml" >"$1/queue/config.yaml.new" &&
    mv "$1/queue/config.yaml.new" "$1/queue/config.yaml"
}
write_route_fixture() {
  mkdir -p "$ROUTE_REPO/queue/items" "$ROUTE_REPO/scripts"
  cp -p "$SOURCE_CLIENT" "$ROUTE_CLIENT" 2>/dev/null || cp "$SOURCE_CLIENT" "$ROUTE_CLIENT"
  write_queue_config "$ROUTE_REPO" route-test-fixture
  write_stale_item "$ROUTE_REPO/queue/items" "$ROUTE_ID" ready
  make_checkout "$ROUTE_REPO" || return 1
  advance_origin "$ROUTE_REPO" "move claim_ref_prefix" route_fixture_advance || return 1
  g git clone -q "$ROUTE_REPO.origin.git" "$ROUTE_EDITED" >/dev/null 2>&1 || return 1
  sed "s#^claim_ref_prefix: .*#claim_ref_prefix: $ROUTE_OLD_PREFIX#" \
    "$ROUTE_EDITED/queue/config.yaml" >"$ROUTE_EDITED/queue/config.yaml.new" &&
    mv "$ROUTE_EDITED/queue/config.yaml.new" "$ROUTE_EDITED/queue/config.yaml"
}

# The fixture of assertions 50 and 51. Its locks repository is its own, because
# the hook fires on every push it receives, and the hook commits through a
# clone of the checkout's origin, so the checkout itself is never touched. The
# client strips the GIT_CONFIG_* family before it pushes, and the hook inherits
# that environment, so the hook sets its own configuration and identity rather
# than reading the machine's.
#
# RETIRES WHEN: confirm_ready_after_claim retires in the client, with 50 and 51.
write_orch_fixture() {
  local items="$ORCH_REPO/queue/items" hook
  mkdir -p "$items" "$ORCH_REPO/scripts"
  cp -p "$SOURCE_CLIENT" "$ORCH_CLIENT" 2>/dev/null || cp "$SOURCE_CLIENT" "$ORCH_CLIENT"
  write_queue_config "$ORCH_REPO" orchestrated-test-fixture
  write_stale_item "$items" "$ORCH_ID" ready
  write_stale_item "$items" "$ORCH_CTRL_ID" ready
  make_checkout "$ORCH_REPO" || return 1
  g git clone -q "$ORCH_REPO.origin.git" "$ORCH_UP" >/dev/null 2>&1 || return 1
  g git init --bare -q --initial-branch=main "$ORCH_LOCKS" >/dev/null 2>&1 || return 1
  git -C "$ORCH_LOCKS" config receive.denyNonFastForwards true
  git -C "$ORCH_LOCKS" config receive.denyDeletes true
  hook="$ORCH_LOCKS/hooks/post-receive"
  cat >"$hook" <<HOOK
#!/bin/sh
# Stands in for an orchestrating session's dispatch commit (assertion 50) and
# for an unrelated merge (assertion 51), each landed once.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_OBJECT_DIRECTORY \\
  GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_QUARANTINE_PATH
GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
GIT_AUTHOR_NAME="hub claim test" GIT_AUTHOR_EMAIL="hub-claim-test@invalid"
GIT_COMMITTER_NAME="hub claim test" GIT_COMMITTER_EMAIL="hub-claim-test@invalid"
export GIT_CONFIG_GLOBAL GIT_CONFIG_SYSTEM GIT_AUTHOR_NAME GIT_AUTHOR_EMAIL \\
  GIT_COMMITTER_NAME GIT_COMMITTER_EMAIL
while read -r old new ref; do
  case "\$ref" in
    refs/heads/claim/$ORCH_ID) what=dispatch ;;
    refs/heads/claim/$ORCH_CTRL_ID) what=unrelated ;;
    *) continue ;;
  esac
  [ -e "$TMPROOT/orch-hook.\$what" ] && continue
  : >"$TMPROOT/orch-hook.\$what"
  cd "$ORCH_UP" || exit 0
  if [ "\$what" = dispatch ]; then
    sed 's/^state: ready\$/state: claimed/' "queue/items/$ORCH_ID.yaml" >"queue/items/$ORCH_ID.yaml.new" &&
      mv "queue/items/$ORCH_ID.yaml.new" "queue/items/$ORCH_ID.yaml"
  else
    printf 'an unrelated merge\n' >>unrelated.txt
  fi
  git add -A && git commit -q -m "\$what" && git push -q origin main >/dev/null 2>&1
done
exit 0
HOOK
  chmod +x "$hook"
}

setup() {
  require_git_version

  TMPROOT=$(mktemp -d "${TMPDIR:-/tmp}/hub-claim-test.XXXXXX") || die "mktemp failed"
  LOCKS="$TMPROOT/hub-locks.git"
  CLONE_A="$TMPROOT/agent-a"
  CLONE_B="$TMPROOT/agent-b"
  FIXTURE_REPO="$TMPROOT/fixture-repo"
  CLIENT="$FIXTURE_REPO/scripts/hub"
  CAP_REPO="$TMPROOT/cap-fixture-repo"
  CAP_CLIENT="$CAP_REPO/scripts/hub"
  CAP_CACHE="$TMPROOT/cap-cache"
  REFUSE_REPO="$TMPROOT/refuse-fixture-repo"
  REFUSE_CLIENT="$REFUSE_REPO/scripts/hub"
  REFUSE_CACHE="$TMPROOT/refuse-cache"
  PART_REPO="$TMPROOT/participation-fixture-repo"
  PART_CLIENT="$PART_REPO/scripts/hub"
  PART_CACHE="$TMPROOT/participation-cache"
  STALE_REPO="$TMPROOT/stale-fixture-repo"
  STALE_CLIENT="$STALE_REPO/scripts/hub"
  STALE_CACHE="$TMPROOT/stale-cache"
  PREDATES_REPO="$TMPROOT/predates-fixture-repo"
  PREDATES_MARKER="$TMPROOT/predates-client-ran"
  NOGIT_REPO="$TMPROOT/not-a-checkout-fixture"
  NOGIT_CLIENT="$NOGIT_REPO/scripts/hub"
  NOGIT_CACHE="$TMPROOT/not-a-checkout-cache"
  ROUTE_REPO="$TMPROOT/route-fixture-repo"
  ROUTE_CLIENT="$ROUTE_REPO/scripts/hub"
  ROUTE_EDITED="$TMPROOT/route-edited-checkout"
  ROUTE_CACHE="$TMPROOT/route-cache"
  ORCH_REPO="$TMPROOT/orchestrated-fixture-repo"
  ORCH_CLIENT="$ORCH_REPO/scripts/hub"
  ORCH_CACHE="$TMPROOT/orchestrated-cache"
  ORCH_LOCKS="$TMPROOT/orchestrated-locks.git"
  ORCH_UP="$TMPROOT/orchestrated-dispatcher"

  # No user, system or inherited git configuration reaches the fixture, and no
  # terminal prompt can block an unattended run.
  export GIT_CONFIG_GLOBAL=/dev/null
  export GIT_CONFIG_SYSTEM=/dev/null
  export GIT_TERMINAL_PROMPT=0
  export GIT_ASKPASS=/bin/true
  export GIT_AUTHOR_NAME="hub claim test"
  export GIT_AUTHOR_EMAIL="hub-claim-test@invalid"
  export GIT_COMMITTER_NAME="$GIT_AUTHOR_NAME"
  export GIT_COMMITTER_EMAIL="$GIT_AUTHOR_EMAIL"
  unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE 2>/dev/null || true

  g git init --bare -q --initial-branch=main "$LOCKS" >/dev/null 2>&1 ||
    die "could not create the bare locks repository"
  # A real locks repository would protect its refs this way, so the fixture
  # proves the property server-side as well as client-side rather than relying
  # on the pusher choosing not to force.
  git -C "$LOCKS" config receive.denyNonFastForwards true
  git -C "$LOCKS" config receive.denyDeletes true

  g git clone -q "$LOCKS" "$CLONE_A" >/dev/null 2>&1 || die "clone A failed"
  g git clone -q "$LOCKS" "$CLONE_B" >/dev/null 2>&1 || die "clone B failed"

  if [ -f "$SOURCE_CLIENT" ]; then
    CLIENT_PRESENT=1
    write_fixture_queue
    write_cap_fixture
    write_refuse_fixture
    write_participation_fixture
    # Each a checkout current with an origin of its own; make_checkout says why.
    local d
    for d in "$FIXTURE_REPO" "$CAP_REPO" "$REFUSE_REPO" "$PART_REPO"; do
      make_checkout "$d" || die "could not make $d a git checkout with an origin"
    done
    write_stale_fixture || die "could not build the stale-checkout fixture"
    write_predates_fixture || die "could not build the predates fixture"
    write_nogit_fixture
    write_route_fixture || die "could not build the routing fixture"
    write_orch_fixture || die "could not build the orchestrated-dispatch fixture"
    # The client names its own exit codes; read them from it rather than
    # keeping a second copy of two numbers here.
    local v
    v=$(grep -Eo '^EX_RACE=[0-9]+' "$SOURCE_CLIENT" | head -n 1 | grep -Eo '[0-9]+$')
    [ -n "$v" ] && EX_RACE="$v"
    v=$(grep -Eo '^EX_FAIL=[0-9]+' "$SOURCE_CLIENT" | head -n 1 | grep -Eo '[0-9]+$')
    [ -n "$v" ] && EX_FAIL="$v"
  fi
  EX_RACE="${HUB_EXIT_RACE_LOST:-$EX_RACE}"
  EX_FAIL="${HUB_EXIT_CALL_FAILED:-$EX_FAIL}"

  # Everything the client touches outside its own directory lives in the
  # fixture too, so a run leaves nothing behind in the user's cache.
  export HUB_LOCKS_URL="$LOCKS"
  export HUB_CACHE_DIR="$TMPROOT/client-cache"
  export HUB_AGENT_TOKEN="racetest-caller"
}

# hub ARGS... - executable if it is, bash if the mode bit is missing, so a
# checkout that lost it does not turn every client assertion into a failure
# about file permissions.
hub() {
  if [ -x "$CLIENT" ]; then g "$CLIENT" "$@"; else g bash "$CLIENT" "$@"; fi
}

# fixture_hub CLIENT CACHE TOKEN ARGS... - one call of another fixture's own
# client, with that fixture's own cache and agent token, so nothing it does is
# counted against the main fixture's concurrency cap. Assertions 35 to 40.
fixture_hub() {
  local c="$1" cache="$2" tok="$3"; shift 3
  ( HUB_CACHE_DIR="$cache" HUB_AGENT_TOKEN="$tok" g bash "$c" "$@" )
}

# probe_client - decides whether the client assertions can say anything true.
# A client that exists but cannot be aimed at the fixture would answer every
# question with a call failure, and a refusal that is really a
# misconfiguration is not evidence of a refusal. `hub doctor` exits 0 only
# after it has read the locks repository and negotiated a dry-run push against
# it, so its own success is the probe.
probe_client() {
  [ "$CLIENT_PRESENT" = "1" ] || return 1
  local out="$TMPROOT/doctor.out" rc=0
  hub doctor >"$out" 2>&1; rc=$?
  if [ "$rc" = "0" ]; then CLIENT_USABLE=1; return 0; fi
  CLIENT_SKIP_REASON="hub doctor exited $rc against the fixture: $(grep -m1 '^FAIL' "$out" | tr -d '\n')"
  return 1
}

# ----------------------------------------------------------- the race gate --

GATE=""
RC_A=99
RC_B=99

# race_push CLONE COMMIT REF TAG - waits on the shared gate, then pushes.
race_push() {
  : >"$TMPROOT/ready.$4"
  local deadline=$((SECONDS + GATE_WAIT_SECONDS))
  while [ ! -e "$GATE" ] && [ "$SECONDS" -lt "$deadline" ]; do :; done
  push_ref "$1" "$2" "$3" "$TMPROOT/push.$4.out"
  printf '%s' "$?" >"$TMPROOT/push.$4.rc"
}

# run_race COMMIT_A COMMIT_B REF
# Two pushers started back to back and released together is as close to
# simultaneous as a shell gets, and closer than two people in two terminals,
# which is the scenario the migration step is named for.
run_race() {
  GATE="$TMPROOT/gate.$$.$SECONDS.$RANDOM"
  rm -f "$TMPROOT/ready.a" "$TMPROOT/ready.b" "$GATE"
  race_push "$CLONE_A" "$1" "$3" a & local pid_a=$!
  race_push "$CLONE_B" "$2" "$3" b & local pid_b=$!
  local deadline=$((SECONDS + GATE_WAIT_SECONDS))
  while { [ ! -e "$TMPROOT/ready.a" ] || [ ! -e "$TMPROOT/ready.b" ]; } &&
        [ "$SECONDS" -lt "$deadline" ]; do :; done
  : >"$GATE"
  wait "$pid_a" >/dev/null 2>&1
  wait "$pid_b" >/dev/null 2>&1
  RC_A=$(cat "$TMPROOT/push.a.rc" 2>/dev/null); RC_A=${RC_A:-99}
  RC_B=$(cat "$TMPROOT/push.b.rc" 2>/dev/null); RC_B=${RC_B:-99}
}

# The same gate, for two whole client invocations rather than two pushes.
# Assertions 19 and 20 are about what happens when one agent runs two hub
# processes at once, which is a thing an agent harness does and a thing no
# per-ref compare-and-swap can arbitrate, so the race has to be run rather
# than argued about.
#
# race_client TAG COMMAND... - waits on the gate, runs the command, records the
# exit status in $TMPROOT/client.TAG.rc and the output in client.TAG.out.
race_client() {
  local tag="$1"; shift
  : >"$TMPROOT/cready.$tag"
  local deadline=$((SECONDS + GATE_WAIT_SECONDS))
  while [ ! -e "$GATE" ] && [ "$SECONDS" -lt "$deadline" ]; do :; done
  g "$@" >"$TMPROOT/client.$tag.out" 2>&1
  printf '%s' "$?" >"$TMPROOT/client.$tag.rc"
}

# open_gate TAG_A TAG_B - releases two racers once both say they are ready.
open_gate() {
  local deadline=$((SECONDS + GATE_WAIT_SECONDS))
  while { [ ! -e "$TMPROOT/cready.$1" ] || [ ! -e "$TMPROOT/cready.$2" ]; } &&
        [ "$SECONDS" -lt "$deadline" ]; do :; done
  : >"$GATE"
}

new_gate() {
  GATE="$TMPROOT/gate.$$.$SECONDS.$RANDOM"
  rm -f "$GATE"
}

client_rc() { local v; v=$(cat "$TMPROOT/client.$1.rc" 2>/dev/null); printf '%s' "${v:-99}"; }

# ------------------------------------------------- the fixture-drift guard --
#
# The fixture writes its own queue configuration, which means the client can
# grow a required key and this file can keep writing yesterday's configuration
# with nothing saying so. What that looks like from the outside is four
# assertions turning into SKIP lines with a configuration message, and a summary
# that still says nothing failed.
#
# Measured 2026-09-09: `max_reclaims_per_item_per_day` arrived in the client,
# the fixture did not carry it, and assertions 08, 09, 14 and 15 went quiet.
# This reads the required-key list out of the client's own `doctor` loop, so the
# list has one home. If that loop is ever rewritten and cannot be read, this
# assertion fails rather than passing on an empty list.
#
# RETIRES WHEN: the fixture stops writing its own configuration, which would
# mean the client reads a configuration this file no longer owns.

client_required_config_keys() {
  awk '
    /for v in locks_repo/ { grab = 1 }
    grab {
      line = $0
      sub(/^[ \t]*for v in[ \t]*/, "", line)
      sub(/;[ \t]*do.*$/, "", line)
      gsub(/\\[ \t]*$/, "", line)
      printf "%s ", line
      if ($0 ~ /;[ \t]*do/) { grab = 0 }
    }
  ' "$SOURCE_CLIENT" 2>/dev/null | tr ' \t' '\n\n' | sed '/^$/d'
}

assert_fixture_config_is_complete() {
  if [ "$CLIENT_PRESENT" != "1" ]; then
    skip 00 "fixture config: no client to read a required-key list from"
    note "scripts/hub is absent, which assertions 07 to 09 and 14 to 15 also report"
    return
  fi
  local keys missing="" k cfg
  keys=$(client_required_config_keys)
  if [ -z "$keys" ]; then
    fail 00 "fixture config: the client's required-key list could not be read from scripts/hub"
    note "the doctor loop this guard parses has changed shape; fix the parse rather than dropping the guard"
    return
  fi
  # Both fixture queues, because the cap fixture decays exactly the same way and
  # a missing key there turns assertion 19 into a call failure that reads like a
  # cap refusal.
  local label
  for cfg in "$FIXTURE_REPO/queue/config.yaml" "$CAP_REPO/queue/config.yaml"; do
    label=main
    [ "$cfg" = "$CAP_REPO/queue/config.yaml" ] && label=cap
    for k in $keys; do
      grep -q "^$k:" "$cfg" || missing="$missing $label/$k"
    done
  done
  if [ -n "$missing" ]; then
    fail 00 "fixture config: the client requires keys a fixture does not write:$missing"
    note "add them to write_fixture_queue or write_cap_fixture, or the client assertions skip on a configuration message"
    return
  fi
  pass 00 "fixture config: every key the client requires is written by both fixtures"
}

# ------------------------------------------------------------ assertions ----

main() {
  fingerprint_repo
  setup

  say "hub claim race test"
  note "git $(git --version | awk '{print $3}'), fixture under \$TMPDIR, no network"
  if [ "$CLIENT_PRESENT" = "1" ]; then
    note "client scripts/hub present; lost-the-race exit $EX_RACE, call-failed exit $EX_FAIL"
  else
    note "client scripts/hub absent; the client assertions will be skipped"
  fi
  say ""

  local ref="refs/heads/claim/$RACE_ID"
  local now future stale
  now=$(ts_shift 0); future=$(ts_shift +30); stale=$(ts_shift -30)

  # -- 00 -------------------------------------------------------------------
  # A precondition rather than a property of the design: it says whether the
  # client assertions below can measure anything at all.
  assert_fixture_config_is_complete

  # -- 01 -------------------------------------------------------------------
  local isolated=1
  case "$TMPROOT" in
    "$REPO_ROOT"|"$REPO_ROOT"/*) isolated=1 ;;
    *) [ -d "$LOCKS" ] && [ -d "$CLONE_A/.git" ] && [ -d "$CLONE_B/.git" ] && isolated=0 ;;
  esac
  assert 01 "fixture: a bare locks repository and two clones, outside the real repository" "$isolated"

  # -- 02 -------------------------------------------------------------------
  local claim_a claim_b nparents=1
  claim_a=$(mk_commit "$CLONE_A" "claim $RACE_ID by agent-a" "$(claim_record "$RACE_ID" agent-a claim "$future")")
  claim_b=$(mk_commit "$CLONE_B" "claim $RACE_ID by agent-b" "$(claim_record "$RACE_ID" agent-b claim "$future")")
  if [ -n "$claim_a" ] && [ -n "$claim_b" ]; then
    nparents=$(git -C "$CLONE_A" cat-file commit "$claim_a" | grep -c '^parent ')
  fi
  if [ "$nparents" = "0" ]; then
    assert 02 "both agents build an orphan claim commit, which can never fast-forward an existing ref" 0
  else
    assert 02 "both agents build an orphan claim commit (found $nparents parents)" 1
  fi

  # -- 03 -------------------------------------------------------------------
  run_race "$claim_a" "$claim_b" "$ref"
  local winner="" loser="" winner_commit="" loser_commit=""
  if [ "$RC_A" = "0" ] && [ "$RC_B" != "0" ]; then
    winner=a; loser=b; winner_commit="$claim_a"; loser_commit="$claim_b"
  elif [ "$RC_B" = "0" ] && [ "$RC_A" != "0" ]; then
    winner=b; loser=a; winner_commit="$claim_b"; loser_commit="$claim_a"
  fi
  if [ -n "$winner" ]; then
    assert 03 "first claim: exactly one of two simultaneous pushes succeeded (winner $winner)" 0
  else
    assert 03 "first claim: exactly one of two simultaneous pushes succeeded (got a=$RC_A b=$RC_B)" 1
  fi

  # -- 04 -------------------------------------------------------------------
  local loser_out=""
  if [ -n "$loser" ]; then
    loser_out="$TMPROOT/push.$loser.out"
    if is_ref_rejection "$loser_out" && ! is_transport_failure "$loser_out"; then
      assert 04 "the loser was refused as a ref rejection, not a transport failure" 0
    else
      assert 04 "the loser was refused as a ref rejection, not a transport failure" 1
      note "$(head -n 3 "$loser_out" | tr '\n' ' ')"
    fi
  else
    assert 04 "the loser was refused as a ref rejection, not a transport failure" 1
  fi

  # -- 05 -------------------------------------------------------------------
  # The loser's objects do reach the locks repository: git transfers the pack
  # and then refuses the ref update. So the property to assert is reachability
  # from the ref, not absence from the object store, and asserting the latter
  # would be a test that fails for a reason the design never claimed.
  local tip="" reachable=1
  tip=$(git -C "$LOCKS" rev-parse "$ref" 2>/dev/null)
  if [ -n "$winner_commit" ] && [ "$tip" = "$winner_commit" ] &&
     ! git -C "$LOCKS" merge-base --is-ancestor "$loser_commit" "$tip" 2>/dev/null; then
    reachable=0
  fi
  assert 05 "the ref holds the winner's commit and the loser's commit is not reachable from it" "$reachable"

  # -- 06 -------------------------------------------------------------------
  # The race above could in principle have been decided by timing rather than
  # by the primitive. This repeats it with no concurrency at all: the loser
  # tries again, unhurried, against a ref it can now see. If 06 passes and 03
  # failed, the fixture is at fault; if 06 fails, the design is.
  #
  # 06 is not redundant with 03, and there is a measurement rather than an
  # argument for that. Run this whole file against a fixture with the server
  # protection off and every push forced, on 2026-09-09, and 03 still passes
  # while 06, 11 and 13 fail: a simultaneous race is decided by the server's
  # ref lock whatever the pusher asked for, so 03 alone cannot tell a
  # compare-and-swap from a force. 06, 11 and 13 can.
  local late_out="$TMPROOT/late.out" late_rc=0 late_clone="$CLONE_B"
  [ "$loser" = "a" ] && late_clone="$CLONE_A"
  if [ -n "$loser" ]; then
    push_ref "$late_clone" "$loser_commit" "$ref" "$late_out"; late_rc=$?
    if [ "$late_rc" != "0" ] && is_ref_rejection "$late_out"; then
      assert 06 "an unhurried repeat of the losing claim is refused too, so 03 measured the primitive and not the timing" 0
    else
      assert 06 "an unhurried repeat of the losing claim is refused too (rc $late_rc)" 1
    fi
  else
    assert 06 "an unhurried repeat of the losing claim is refused too" 1
  fi

  # -- 07 -------------------------------------------------------------------
  # The client's own classifier, run over the bytes this run captured. See the
  # finding in the header: the simultaneous loser and the sequential loser get
  # different words for the same event, so a classifier verified against
  # hand-written fixtures can be complete and still be wrong.
  if [ "$CLIENT_PRESENT" = "1" ] && [ -n "$loser_out" ]; then
    local fnfile="$TMPROOT/is_race_output.sh"
    sed -n '/^is_race_output()/,/^}/p' "$SOURCE_CLIENT" >"$fnfile" 2>/dev/null
    if [ -s "$fnfile" ] && . "$fnfile" 2>/dev/null && type is_race_output >/dev/null 2>&1; then
      local sequential_out="$late_out"
      if is_race_output "$(cat "$loser_out")" && is_race_output "$(cat "$sequential_out")"; then
        assert 07 "client: its is_race_output recognises both the simultaneous and the sequential loser output" 0
      else
        assert 07 "client: its is_race_output recognises both the simultaneous and the sequential loser output" 1
        note "simultaneous: $(head -n 2 "$loser_out" | tr '\n' ' ')"
      fi
    else
      skip 07 "client: its is_race_output recognises the loser output this run produced"
      note "no is_race_output function found in the client to extract"
    fi
  else
    skip 07 "client: its is_race_output recognises the loser output this run produced"
    note "$CLIENT_SKIP_REASON"
  fi

  # -- 08 and 09 ------------------------------------------------------------
  # Section 9.4 names this as the one thing the client must get right: lost the
  # race and the call failed are different exit codes, because folding an
  # expired credential into "someone else got there first" makes an agent spin
  # through the whole queue reporting nothing wrong. Two assertions, because
  # one is satisfied by a client that returns the same number twice.
  local probe_ok=1
  if probe_client; then probe_ok=0; fi
  if [ "$probe_ok" = "0" ]; then
    local out rc
    out="$TMPROOT/client.claim.out"
    hub claim "$RACE_ID" >"$out" 2>&1; rc=$?
    if [ "$rc" = "$EX_RACE" ]; then
      assert 08 "client: claiming an item held by another agent exits $EX_RACE, the lost-the-race code" 0
    else
      assert 08 "client: claiming an item held by another agent exits $EX_RACE, got $rc" 1
      note "$(head -n 2 "$out" | tr '\n' ' ')"
    fi

    out="$TMPROOT/client.callfail.out"
    HUB_LOCKS_URL="$TMPROOT/there-is-no-such-locks-repository.git" \
      hub claim "$RACE_ID" >"$out" 2>&1; rc=$?
    if [ "$rc" = "$EX_FAIL" ] && [ "$EX_FAIL" != "$EX_RACE" ]; then
      assert 09 "client: an unreachable locks repository exits $EX_FAIL, a different code from losing the race" 0
    else
      assert 09 "client: an unreachable locks repository exits $EX_FAIL and not $EX_RACE, got $rc" 1
      note "$(head -n 2 "$out" | tr '\n' ' ')"
    fi
  else
    skip 08 "client: claiming an item held by another agent exits with the lost-the-race code"
    note "$CLIENT_SKIP_REASON"
    skip 09 "client: an unreachable locks repository exits with the call-failed code"
    note "$CLIENT_SKIP_REASON"
  fi

  # -- 10 and 11 ------------------------------------------------------------
  # The heartbeat is the same compare-and-swap with a parent. Both agents
  # fetch, both read the same tip, both build a child of it. These records
  # carry a long-expired lease so the tip is stale when the reclaim assertions
  # reach it.
  g git -C "$CLONE_A" fetch -q origin '+refs/heads/claim/*:refs/remotes/origin/claim/*' >/dev/null 2>&1
  g git -C "$CLONE_B" fetch -q origin '+refs/heads/claim/*:refs/remotes/origin/claim/*' >/dev/null 2>&1
  local seen_a seen_b beat_a beat_b beat_winner=""
  seen_a=$(git -C "$CLONE_A" rev-parse "refs/remotes/origin/claim/$RACE_ID" 2>/dev/null)
  seen_b=$(git -C "$CLONE_B" rev-parse "refs/remotes/origin/claim/$RACE_ID" 2>/dev/null)
  beat_a=$(mk_commit "$CLONE_A" "beat $RACE_ID by agent-a" "$(claim_record "$RACE_ID" agent-a beat "$stale")" "$seen_a")
  beat_b=$(mk_commit "$CLONE_B" "beat $RACE_ID by agent-b" "$(claim_record "$RACE_ID" agent-b beat "$stale")" "$seen_b")
  run_race "$beat_a" "$beat_b" "$ref"
  if [ "$RC_A" = "0" ] && [ "$RC_B" != "0" ]; then beat_winner="$beat_a"
  elif [ "$RC_B" = "0" ] && [ "$RC_A" != "0" ]; then beat_winner="$beat_b"; fi
  if [ -n "$beat_winner" ]; then
    assert 10 "heartbeat: two children of one tip raced, exactly one succeeded" 0
  else
    assert 10 "heartbeat: two children of one tip raced, exactly one succeeded (got a=$RC_A b=$RC_B)" 1
  fi

  local new_tip parent depth
  new_tip=$(git -C "$LOCKS" rev-parse "$ref" 2>/dev/null)
  parent=$(git -C "$LOCKS" rev-list --parents -n 1 "$new_tip" 2>/dev/null | awk '{print $2}')
  depth=$(git -C "$LOCKS" rev-list --count "$new_tip" 2>/dev/null)
  if [ "$new_tip" = "$beat_winner" ] && [ "$parent" = "$tip" ] && [ "$depth" = "2" ]; then
    assert 11 "the ref advanced by exactly one commit whose parent is the tip both agents read" 0
  else
    assert 11 "the ref advanced by exactly one commit whose parent is the tip both agents read (parent $parent, depth $depth)" 1
  fi

  # -- 12 and 13 ------------------------------------------------------------
  # The tip's lease ran out 30 hours ago, well past the 12 hour batch lease and
  # its 60 minute grace, so a reclaim is permitted by policy. Git neither knows
  # nor needs to: a reclaim is a child of the tip like anything else, so two
  # agents cannot both reclaim. That is what 12 and 13 measure. Whether the
  # lease had in fact elapsed is the client's judgement and is measured by 15.
  g git -C "$CLONE_A" fetch -q origin '+refs/heads/claim/*:refs/remotes/origin/claim/*' >/dev/null 2>&1
  g git -C "$CLONE_B" fetch -q origin '+refs/heads/claim/*:refs/remotes/origin/claim/*' >/dev/null 2>&1
  local stale_tip_a stale_tip_b rec_a rec_b rc_rec_a=0 rc_rec_b=0
  stale_tip_a=$(git -C "$CLONE_A" rev-parse "refs/remotes/origin/claim/$RACE_ID" 2>/dev/null)
  stale_tip_b=$(git -C "$CLONE_B" rev-parse "refs/remotes/origin/claim/$RACE_ID" 2>/dev/null)
  rec_a=$(mk_commit "$CLONE_A" "reclaim $RACE_ID by agent-a" "$(claim_record "$RACE_ID" agent-a reclaim "$future")" "$stale_tip_a")
  # Built before A pushes, because the second agent's whole situation is that
  # it still believes the tip it read.
  rec_b=$(mk_commit "$CLONE_B" "reclaim $RACE_ID by agent-b" "$(claim_record "$RACE_ID" agent-b reclaim "$future")" "$stale_tip_b")
  push_ref "$CLONE_A" "$rec_a" "$ref" "$TMPROOT/reclaim.a.out"; rc_rec_a=$?
  if [ "$rc_rec_a" = "0" ]; then
    assert 12 "stale lease: a reclaim appended as a child of the expired tip succeeded" 0
  else
    assert 12 "stale lease: a reclaim appended as a child of the expired tip succeeded (rc $rc_rec_a)" 1
    note "$(head -n 2 "$TMPROOT/reclaim.a.out" | tr '\n' ' ')"
  fi
  push_ref "$CLONE_B" "$rec_b" "$ref" "$TMPROOT/reclaim.b.out"; rc_rec_b=$?
  if [ "$rc_rec_b" != "0" ] && is_ref_rejection "$TMPROOT/reclaim.b.out"; then
    assert 13 "a second reclaim built on the pre-reclaim tip was refused, so two agents cannot both reclaim" 0
  else
    assert 13 "a second reclaim built on the pre-reclaim tip was refused (rc $rc_rec_b)" 1
  fi

  # -- 14 and 15 ------------------------------------------------------------
  # HUB.md: hand-back appends a handoff commit and does not release the claim,
  # so finished work never looks free again while Brett is away. The ref is
  # append-only either way, so git cannot enforce this and the client is the
  # only thing that can.
  #
  # 15 is a paired assertion on purpose. A handoff tip whose lease expired long
  # ago must be refused, while an ordinary claim tip whose lease expired just
  # as long ago must be reclaimable. Testing only the refusal would pass on a
  # client that refuses everything old, which is a different bug wearing the
  # same green tick.
  local href="refs/heads/claim/$HANDOFF_ID" eref="refs/heads/claim/$EXPIRED_ID"
  local h1 h2 e1
  h1=$(mk_commit "$CLONE_A" "claim $HANDOFF_ID by agent-a" "$(claim_record "$HANDOFF_ID" agent-a claim "$stale")")
  push_ref "$CLONE_A" "$h1" "$href" "$TMPROOT/handoff.1.out"
  h2=$(mk_commit "$CLONE_A" "handoff $HANDOFF_ID by agent-a" \
         "$(claim_record "$HANDOFF_ID" agent-a handoff "$stale")"$'\n'"branch: agent/$HANDOFF_ID/agent-a" "$h1")
  push_ref "$CLONE_A" "$h2" "$href" "$TMPROOT/handoff.2.out"
  e1=$(mk_commit "$CLONE_A" "claim $EXPIRED_ID by agent-a" "$(claim_record "$EXPIRED_ID" agent-a claim "$stale")")
  push_ref "$CLONE_A" "$e1" "$eref" "$TMPROOT/expired.1.out"

  if [ "$probe_ok" = "0" ]; then
    local hc_out="$TMPROOT/client.handoff.claim.out" hc_rc=0
    hub claim "$HANDOFF_ID" >"$hc_out" 2>&1; hc_rc=$?
    if [ "$hc_rc" = "$EX_RACE" ]; then
      assert 14 "client: refuses to claim an item whose tip is a handoff, with the held code and not a call failure" 0
    else
      assert 14 "client: refuses to claim an item whose tip is a handoff (expected $EX_RACE, got $hc_rc)" 1
      note "$(head -n 2 "$hc_out" | tr '\n' ' ')"
    fi

    local ec_out="$TMPROOT/client.expired.claim.out" ec_rc=0
    hub claim "$EXPIRED_ID" >"$ec_out" 2>&1; ec_rc=$?
    if [ "$hc_rc" = "$EX_RACE" ] && [ "$ec_rc" = "0" ]; then
      assert 15 "client: a handoff tip is not reclaimable however old its lease, while an equally old ordinary claim is" 0
    else
      assert 15 "client: a handoff tip is not reclaimable however old its lease (handoff $hc_rc, ordinary $ec_rc; the ordinary one should be 0)" 1
      note "$(head -n 2 "$ec_out" | tr '\n' ' ')"
    fi
  else
    skip 14 "client: refuses to claim an item whose tip is a handoff"
    note "$CLIENT_SKIP_REASON"
    skip 15 "client: a handoff tip is not reclaimable however old its lease"
    note "$CLIENT_SKIP_REASON"
  fi

  # -- 16 -------------------------------------------------------------------
  # A claim ref is never deleted, on purpose, so the lock history stays
  # auditable. That makes the existence of a ref the wrong question for `hub
  # ready`: after a release the ref is still there and its tip says release,
  # and `hub claim` will take that item. An item filtered out of ready because
  # a ref exists is retryable work that no polling agent can ever see again.
  #
  # This asserts HUB.md's condition 4 in full rather than the release case
  # alone, and it is four-way on purpose. A client that stopped filtering
  # altogether would list the handoff and fail; a client that filters on
  # existence hides the released and the abandoned one and fails; and a client
  # that offered the live claim would fail too.
  local rel_ref="refs/heads/claim/$RELEASED_ID" r1 r2
  r1=$(mk_commit "$CLONE_A" "claim $RELEASED_ID by agent-a" "$(claim_record "$RELEASED_ID" agent-a claim "$future")")
  push_ref "$CLONE_A" "$r1" "$rel_ref" "$TMPROOT/released.1.out"
  r2=$(mk_commit "$CLONE_A" "release $RELEASED_ID by agent-a" "$(claim_record "$RELEASED_ID" agent-a release "$future")" "$r1")
  push_ref "$CLONE_A" "$r2" "$rel_ref" "$TMPROOT/released.2.out"

  # Another agent's claim, 30 hours stale against a 60 minute grace, which is
  # eligible for a reclaim and so is claimable work.
  local ab_ref="refs/heads/claim/$ABANDONED_ID" ab1
  ab1=$(mk_commit "$CLONE_A" "claim $ABANDONED_ID by agent-a" "$(claim_record "$ABANDONED_ID" agent-a claim "$stale")")
  push_ref "$CLONE_A" "$ab1" "$ab_ref" "$TMPROOT/abandoned.1.out"

  if [ "$probe_ok" = "0" ]; then
    local ready_out="$TMPROOT/client.ready.out" ready_ok=0
    hub ready >"$ready_out" 2>"$TMPROOT/client.ready.err"
    grep -q "^$RELEASED_ID " "$ready_out"    || ready_ok=1   # released: free
    grep -q "^$ABANDONED_ID " "$ready_out"   || ready_ok=1   # lease and grace elapsed: free
    grep -q "^$HANDOFF_ID " "$ready_out"     && ready_ok=1   # handoff: never free
    grep -q "^$RACE_ID " "$ready_out"        && ready_ok=1   # live lease: held
    if [ "$ready_ok" = "0" ]; then
      assert 16 "client: ready answers HUB.md condition 4, so a released and an abandoned claim ref are listed while a handoff and a live claim are not" 0
    else
      assert 16 "client: ready answers HUB.md condition 4 (released, abandoned, handoff, live)" 1
      note "listed: released $(grep -c "^$RELEASED_ID " "$ready_out"), abandoned $(grep -c "^$ABANDONED_ID " "$ready_out"), handoff $(grep -c "^$HANDOFF_ID " "$ready_out"), live $(grep -c "^$RACE_ID " "$ready_out")"
    fi
  else
    skip 16 "client: ready answers HUB.md condition 4 rather than filtering on whether a ref exists"
    note "$CLIENT_SKIP_REASON"
  fi

  # -- 42 -------------------------------------------------------------------
  # A one-item status view joins the queue file to the live claim tip. The
  # absence case is not a failed read: this client has a distinct call-failed
  # exit code, and a cache that once held the ref does not make a failed live
  # read authoritative. Check all three outcomes, and check the command leaves
  # the remote refs exactly as they were.
  if [ "$probe_ok" = "0" ]; then
    local status_release="$TMPROOT/client.status.release.out"
    local status_handoff="$TMPROOT/client.status.handoff.out"
    local status_chat="$TMPROOT/client.status.chat.out"
    local status_live="$TMPROOT/client.status.live.out"
    local status_absent="$TMPROOT/client.status.absent.out"
    local status_blocked="$TMPROOT/client.status.blocked.out"
    local status_failed="$TMPROOT/client.status.failed.out"
    local status_before status_after status_field status_rc=0 status_bad_rc=0 status_ok=0
    local status_locks="$TMPROOT/status-locks.git" status_bad_before status_bad_after
    local bad_id bad_body bad_sha bad_ref bad_out bad_rc status_seed_ok=0

    # These fixture commits precede the ref snapshot. Each malformed record
    # has a separate id and ref in a separate local locks repository, so later
    # claim and cap assertions never ingest an unreadable claim.yaml.
    g git init --bare -q --initial-branch=main "$status_locks" >/dev/null 2>&1 || status_seed_ok=1
    for bad_id in "$STATUS_NO_ACTION_ID" "$STATUS_BAD_ACTION_ID" "$STATUS_NO_AGENT_ID" \
                  "$STATUS_NO_LEASE_ID" "$STATUS_BAD_LEASE_ID" "$STATUS_WRONG_ID" \
                  "$STATUS_NO_RECORD_ID" "$STATUS_NO_HANDOFF_BRANCH_ID" "$STATUS_BAD_HANDOFF_BRANCH_ID" \
                  "$STATUS_CHAT_HANDOFF_ID" "$STATUS_BAD_CHAT_REASON_ID" "$STATUS_EMPTY_CHAT_BRANCH_ID"; do
      bad_body=$(claim_record "$bad_id" status-fixture claim "$future")
      case $bad_id in
        "$STATUS_NO_ACTION_ID") bad_body=$(printf '%s\n' "$bad_body" | sed '/^action:/d') ;;
        "$STATUS_BAD_ACTION_ID") bad_body=$(printf '%s\n' "$bad_body" | sed 's/^action: claim$/action: bogus/') ;;
        "$STATUS_NO_HANDOFF_BRANCH_ID") bad_body=$(printf '%s\n' "$bad_body" | sed 's/^action: claim$/action: handoff/; /^branch:/d') ;;
        "$STATUS_BAD_HANDOFF_BRANCH_ID") bad_body=$(printf '%s\n' "$bad_body" | sed 's/^action: claim$/action: handoff/'); bad_body="$bad_body
branch: arbitrary/branch
reason: hand-back in chat" ;;
        "$STATUS_CHAT_HANDOFF_ID"|"$STATUS_BAD_CHAT_REASON_ID"|"$STATUS_EMPTY_CHAT_BRANCH_ID")
          bad_body=$(printf '%s\n' "$bad_body" | sed 's/^action: claim$/action: handoff/; /^branch:/d')
          bad_body="$bad_body
reason: hand-back in chat"
          case $bad_id in
            "$STATUS_BAD_CHAT_REASON_ID") bad_body=$(printf '%s\n' "$bad_body" | sed 's/^reason: .*/reason: not-a-chat-handoff/') ;;
            "$STATUS_EMPTY_CHAT_BRANCH_ID") bad_body="$bad_body
branch:" ;;
          esac ;;
        "$STATUS_NO_AGENT_ID") bad_body=$(printf '%s\n' "$bad_body" | sed '/^agent:/d') ;;
        "$STATUS_NO_LEASE_ID") bad_body=$(printf '%s\n' "$bad_body" | sed '/^lease_until:/d') ;;
        "$STATUS_BAD_LEASE_ID") bad_body=$(printf '%s\n' "$bad_body" | sed 's/^lease_until: .*/lease_until: not-a-date/') ;;
        "$STATUS_WRONG_ID") bad_body=$(printf '%s\n' "$bad_body" | sed "s/^id: $bad_id$/id: T-other/") ;;
      esac
      if [ "$bad_id" = "$STATUS_NO_RECORD_ID" ]; then
        # An empty tree gives the ref a real commit with no claim.yaml at all.
        bad_sha=$(git -C "$CLONE_A" commit-tree \
          "$(git -C "$CLONE_A" mktree </dev/null)" -m "missing claim record $bad_id")
      else
        bad_sha=$(mk_commit "$CLONE_A" "malformed status fixture $bad_id" "$bad_body")
      fi
      bad_ref="refs/heads/claim/$bad_id"
      [ -n "$bad_sha" ] || status_seed_ok=1
      if [ -n "$bad_sha" ]; then
        g git -C "$CLONE_A" push "$status_locks" "$bad_sha:$bad_ref" \
          >"$TMPROOT/status.seed.$bad_id.out" 2>&1 || status_seed_ok=1
      fi
    done
    status_before=$(git -C "$LOCKS" for-each-ref --format='%(refname) %(objectname)' refs/heads/claim/)
    status_bad_before=$(git -C "$status_locks" for-each-ref --format='%(refname) %(objectname)' refs/heads/claim/)
    hub status "$RELEASED_ID" >"$status_release" 2>&1; [ "$?" = "0" ] || status_rc=1
    hub status "$HANDOFF_ID" >"$status_handoff" 2>&1; [ "$?" = "0" ] || status_rc=1
    hub status "$RACE_ID" >"$status_live" 2>&1; [ "$?" = "0" ] || status_rc=1
    hub status "$SELF_ID" >"$status_absent" 2>&1; [ "$?" = "0" ] || status_rc=1
    hub status "$STATUS_BLOCKED_ID" >"$status_blocked" 2>&1; [ "$?" = "0" ] || status_rc=1
    ( HUB_LOCKS_URL="$status_locks" HUB_CACHE_DIR="$TMPROOT/status-cache" \
        hub status "$STATUS_CHAT_HANDOFF_ID" ) >"$status_chat" 2>&1; [ "$?" = "0" ] || status_rc=1
    for bad_id in "$STATUS_NO_ACTION_ID" "$STATUS_BAD_ACTION_ID" "$STATUS_NO_AGENT_ID" \
                  "$STATUS_NO_LEASE_ID" "$STATUS_BAD_LEASE_ID" "$STATUS_WRONG_ID" \
                  "$STATUS_NO_RECORD_ID" "$STATUS_NO_HANDOFF_BRANCH_ID" "$STATUS_BAD_HANDOFF_BRANCH_ID" \
                  "$STATUS_BAD_CHAT_REASON_ID" "$STATUS_EMPTY_CHAT_BRANCH_ID"; do
      bad_out="$TMPROOT/client.status.$bad_id.out"
      ( HUB_LOCKS_URL="$status_locks" HUB_CACHE_DIR="$TMPROOT/status-cache" \
          hub status "$bad_id" ) >"$bad_out" 2>&1; bad_rc=$?
      [ "$bad_rc" = "$EX_FAIL" ] || status_ok=1
      grep -Fxq 'claim: unknown' "$bad_out" || status_ok=1
      grep -Fxq 'claim: absent' "$bad_out" && status_ok=1
    done
    ( HUB_LOCKS_URL="$TMPROOT/no-such-locks.git" hub status "$RELEASED_ID" ) \
      >"$status_failed" 2>&1; status_bad_rc=$?
    status_after=$(git -C "$LOCKS" for-each-ref --format='%(refname) %(objectname)' refs/heads/claim/)
    status_bad_after=$(git -C "$status_locks" for-each-ref --format='%(refname) %(objectname)' refs/heads/claim/)

    [ "$status_seed_ok" = "0" ] || status_ok=1
    [ "$status_rc" = "0" ] || status_ok=1
    [ "$status_bad_rc" = "$EX_FAIL" ] || status_ok=1
    [ "$status_before" = "$status_after" ] || status_ok=1
    [ "$status_bad_before" = "$status_bad_after" ] || status_ok=1
    for status_field in id title repo state claimable blocked_by evidence retires_when; do
      grep -q "^$status_field:" "$status_release" || status_ok=1
    done
    grep -Fxq "id: $RELEASED_ID" "$status_release" || status_ok=1
    grep -Fxq 'repo: metasalmon' "$status_release" || status_ok=1
    grep -Fxq 'state: ready' "$status_release" || status_ok=1
    grep -Fxq 'claimable: true' "$status_release" || status_ok=1
    grep -Fxq 'claim: release' "$status_release" || status_ok=1
    grep -Fxq 'claim: handoff' "$status_handoff" || status_ok=1
    grep -Fxq 'agent: agent-a' "$status_handoff" || status_ok=1
    grep -Fxq "lease_until: $stale" "$status_handoff" || status_ok=1
    grep -Fxq "branch: agent/$HANDOFF_ID/agent-a" "$status_handoff" || status_ok=1
    grep -Fxq 'claim: handoff' "$status_chat" || status_ok=1
    grep -Fxq 'branch: ' "$status_chat" || status_ok=1
    grep -Fxq 'reason: hand-back in chat' "$status_chat" || status_ok=1
    grep -Fxq 'claim: reclaim' "$status_live" || status_ok=1
    grep -Fxq 'claim: absent' "$status_absent" || status_ok=1
    grep -Fxq "blocked_by: [$STATUS_DONE_ID]" "$status_blocked" || status_ok=1
    grep -Fxq 'claim: absent' "$status_blocked" || status_ok=1
    grep -Fxq 'claim: unknown' "$status_failed" || status_ok=1
    grep -Fxq 'claim: absent' "$status_failed" && status_ok=1
    if [ "$status_ok" = "0" ]; then
      assert 42 "client: status joins one queue item to the live claim tip, distinguishes absent, release, handoff and live, fails closed on an unreadable remote, and writes no claim ref" 0
    else
      assert 42 "client: status distinguishes queue and claim states without treating a failed locks read as an absent ref (status calls $status_rc, failed read rc $status_bad_rc wanted $EX_FAIL)" 1
      note "release: $(tr '\n' '|' <"$status_release")"
      note "handoff: $(tr '\n' '|' <"$status_handoff")"
      note "reclaim: $(tr '\n' '|' <"$status_live")"
      note "absent: $(tr '\n' '|' <"$status_absent")"
      note "resolved blocker: $(tr '\n' '|' <"$status_blocked")"
      for bad_id in "$STATUS_NO_ACTION_ID" "$STATUS_BAD_ACTION_ID" "$STATUS_NO_AGENT_ID" \
                    "$STATUS_NO_LEASE_ID" "$STATUS_BAD_LEASE_ID" "$STATUS_WRONG_ID" \
                    "$STATUS_NO_RECORD_ID" "$STATUS_NO_HANDOFF_BRANCH_ID" "$STATUS_BAD_HANDOFF_BRANCH_ID"; do
        note "malformed $bad_id: $(tr '\n' '|' <"$TMPROOT/client.status.$bad_id.out")"
      done
      note "failed read: $(tr '\n' '|' <"$status_failed")"
      note "malformed refs seeded: $([ "$status_seed_ok" = "0" ] && echo yes || echo no)"
      note "remote refs unchanged: $([ "$status_before" = "$status_after" ] && echo yes || echo no)"
      note "malformed fixture refs unchanged: $([ "$status_bad_before" = "$status_bad_after" ] && echo yes || echo no)"
    fi
  else
    skip 42 "client: status joins one queue item to the live claim tip and fails closed on a failed locks read"
    note "$CLIENT_SKIP_REASON"
  fi

  # -- 17 and 18 ------------------------------------------------------------
  # An agent retrying `hub claim` on an item it claimed itself. While the lease
  # is live that is idempotent and must not touch the ref. Once the lease has
  # run out it is not idempotent at all: another agent is eligible to reclaim
  # after the grace, so answering "you still hold it" without renewing the
  # record puts two agents on one item and tells neither of them.
  #
  # Paired for the same reason as 15: a client that always renews passes 17 and
  # fails 18, and a client that never renews passes 18 and fails 17.
  local self_ref="refs/heads/claim/$SELF_ID" s1 self_tip self_rc=0 self_lease self_act
  s1=$(mk_commit "$CLONE_A" "claim $SELF_ID by $HUB_AGENT_TOKEN" \
        "$(claim_record "$SELF_ID" "$HUB_AGENT_TOKEN" claim "$stale")")
  push_ref "$CLONE_A" "$s1" "$self_ref" "$TMPROOT/self.1.out"

  if [ "$probe_ok" = "0" ]; then
    hub claim "$SELF_ID" >"$TMPROOT/client.self.out" 2>&1; self_rc=$?
    self_tip=$(git -C "$LOCKS" rev-parse "$self_ref" 2>/dev/null)
    self_lease=$(tip_value "$self_ref" lease_until)
    self_act=$(tip_value "$self_ref" action)
    if [ "$self_rc" = "0" ] && [ "$self_tip" != "$s1" ] &&
       [ "$(git -C "$LOCKS" rev-list --parents -n 1 "$self_tip" | awk '{print $2}')" = "$s1" ] &&
       [[ "$self_lease" > "$now" ]]; then
      assert 17 "client: claiming an item this agent holds on an expired lease renews the record instead of reporting success" 0
    else
      assert 17 "client: claiming an item this agent holds on an expired lease renews the record (rc $self_rc, tip moved: $([ "$self_tip" != "$s1" ] && echo yes || echo no), action ${self_act:-none}, lease ${self_lease:-none})" 1
      note "$(head -n 3 "$TMPROOT/client.self.out" | tr '\n' ' ')"
    fi

    local again_rc=0 again_tip
    hub claim "$SELF_ID" >"$TMPROOT/client.self2.out" 2>&1; again_rc=$?
    again_tip=$(git -C "$LOCKS" rev-parse "$self_ref" 2>/dev/null)
    if [ "$again_rc" = "0" ] && [ "$again_tip" = "$self_tip" ]; then
      assert 18 "client: claiming an item this agent holds on a live lease is idempotent and does not move the ref" 0
    else
      assert 18 "client: claiming an item this agent holds on a live lease is idempotent (rc $again_rc, tip moved: $([ "$again_tip" != "$self_tip" ] && echo yes || echo no))" 1
      note "$(head -n 3 "$TMPROOT/client.self2.out" | tr '\n' ' ')"
    fi
  else
    skip 17 "client: an expired self-claim is renewed rather than reported as still held"
    note "$CLIENT_SKIP_REASON"
    skip 18 "client: a live self-claim is idempotent"
    note "$CLIENT_SKIP_REASON"
  fi

  # -- 19 -------------------------------------------------------------------
  # The concurrency cap is the one rule in the protocol that is not a question
  # about one ref, so git cannot arbitrate it: two `hub claim` processes for one
  # agent on two different items both read a count of zero, both push, and both
  # pushes are correct on their own. With max_concurrent_claims of 1 that leaves
  # the agent holding two items and nothing in the locks repository saying so.
  #
  # This runs the two processes for real, through the same gate the push race
  # uses, against a fixture whose cap is 1.
  if [ "$probe_ok" = "0" ]; then
    local cap_rc_a cap_rc_b cap_refs cap_ok=1
    # One warm-up call, so the race measures the cap and nothing else: a cold
    # cache would have the two processes racing to create the object store and
    # to mint the token as well, and a failure there would look like a cap
    # refusal in the exit code.
    ( unset HUB_AGENT_TOKEN
      HUB_CACHE_DIR="$CAP_CACHE" HUB_SESSION_KEY="cap-race-session" \
        g bash "$CAP_CLIENT" doctor ) >"$TMPROOT/cap.warmup.out" 2>&1
    rm -f "$TMPROOT/cready.capa" "$TMPROOT/cready.capb"
    new_gate
    ( unset HUB_AGENT_TOKEN
      HUB_CACHE_DIR="$CAP_CACHE" HUB_SESSION_KEY="cap-race-session" \
        race_client capa bash "$CAP_CLIENT" claim "$CAP_ID_A" ) & local cpid_a=$!
    ( unset HUB_AGENT_TOKEN
      HUB_CACHE_DIR="$CAP_CACHE" HUB_SESSION_KEY="cap-race-session" \
        race_client capb bash "$CAP_CLIENT" claim "$CAP_ID_B" ) & local cpid_b=$!
    open_gate capa capb
    wait "$cpid_a" >/dev/null 2>&1
    wait "$cpid_b" >/dev/null 2>&1
    cap_rc_a=$(client_rc capa)
    cap_rc_b=$(client_rc capb)
    cap_refs=$(git -C "$LOCKS" for-each-ref --format='%(refname)' 'refs/heads/claim/C-*' 2>/dev/null | grep -c .)
    # One claim landed, one call was refused, and the refusal is a 3: a cap that
    # is already full is a precondition this agent failed, not a race it lost.
    if [ "$cap_refs" = "1" ] &&
       { { [ "$cap_rc_a" = "0" ] && [ "$cap_rc_b" = "$EX_FAIL" ]; } ||
         { [ "$cap_rc_b" = "0" ] && [ "$cap_rc_a" = "$EX_FAIL" ]; }; }; then
      assert 19 "client: two simultaneous claims by one agent against a cap of one leave exactly one claim" 0
    else
      assert 19 "client: two simultaneous claims by one agent against a cap of one leave exactly one claim (rc $cap_rc_a and $cap_rc_b, claim refs $cap_refs)" 1
      note "a: $(head -n 3 "$TMPROOT/client.capa.out" | tr '\n' ' ')"
      note "b: $(head -n 3 "$TMPROOT/client.capb.out" | tr '\n' ' ')"
      # The client's lock warnings come at the end of its output, below the
      # three lines above. "not releasing the claim lock" there says both
      # processes held the lock at once; none says they took it in turn and the
      # second miscounted. Until hub item B-445 the log could not tell the two.
      note "lock warnings: $(grep -h 'claim lock' "$TMPROOT/client.capa.out" "$TMPROOT/client.capb.out" | tr '\n' ' ')"
    fi
    : "$cap_ok"
  else
    skip 19 "client: two simultaneous claims by one agent cannot both pass a cap of one"
    note "$CLIENT_SKIP_REASON"
  fi

  # -- 20 -------------------------------------------------------------------
  # The agent token is minted once per session and cached. Two first calls in
  # one session that both find the cache empty mint two identities, and the
  # loser's claim then belongs to an agent that its own later beat, release and
  # done calls cannot recognise: the item is held by a stranger who is itself.
  #
  # Repeated, because the window is small and a single pass proves nothing about
  # a race. Every repetition gets an empty cache directory of its own.
  if [ "$probe_ok" = "0" ]; then
    local i tok_a tok_b tok_cache differed=0 rounds=6 unreadable=0
    for i in 1 2 3 4 5 6; do
      tok_cache="$TMPROOT/tok-cache-$i"
      rm -f "$TMPROOT/cready.toka" "$TMPROOT/cready.tokb"
      new_gate
      ( unset HUB_AGENT_TOKEN
        HUB_CACHE_DIR="$tok_cache" HUB_SESSION_KEY="token-race-session" \
          race_client toka bash "$CLIENT" doctor ) & local tpid_a=$!
      ( unset HUB_AGENT_TOKEN
        HUB_CACHE_DIR="$tok_cache" HUB_SESSION_KEY="token-race-session" \
          race_client tokb bash "$CLIENT" doctor ) & local tpid_b=$!
      open_gate toka tokb
      wait "$tpid_a" >/dev/null 2>&1
      wait "$tpid_b" >/dev/null 2>&1
      tok_a=$(sed -n 's/.*agent token \([A-Za-z0-9_-]*\).*/\1/p' "$TMPROOT/client.toka.out" | head -n 1)
      tok_b=$(sed -n 's/.*agent token \([A-Za-z0-9_-]*\).*/\1/p' "$TMPROOT/client.tokb.out" | head -n 1)
      if [ -z "$tok_a" ] || [ -z "$tok_b" ]; then unreadable=1; break; fi
      [ "$tok_a" = "$tok_b" ] || differed=$((differed + 1))
    done
    if [ "$unreadable" = "1" ]; then
      assert 20 "client: two first calls in one session agree about the agent token" 1
      note "no 'agent token' line to read from a doctor run; the report changed shape"
      note "a: $(head -n 3 "$TMPROOT/client.toka.out" | tr '\n' ' ')"
    elif [ "$differed" = "0" ]; then
      assert 20 "client: two first calls in one session mint one agent token, over $rounds races against an empty cache" 0
    else
      assert 20 "client: two first calls in one session mint one agent token ($differed of $rounds races produced two identities)" 1
    fi
  else
    skip 20 "client: two first calls in one session agree about the agent token"
    note "$CLIENT_SKIP_REASON"
  fi

  # -- 22 and 23 ------------------------------------------------------------
  # What `hub done` tells an agent to do once the branch is pushed. The grant in
  # HUB.md is scoped by participation: one draft pull request is authorized in a
  # repository nobody but Brett has ever contributed to, and in a repository
  # anyone else has worked in the agent stops, drafts the body in chat, and
  # waits.
  #
  # Until 2026-09-10 the client branched on the forge instead. Every GitHub
  # member got the draft-pull-request instruction, which includes two members
  # that are not solo, so the client was telling an agent to do the thing the
  # grant forbids and a compliant agent would have done it. That is the failure
  # these two assertions exist to catch, and it is the reason they check the
  # instruction rather than the compare URL: the URL was right in both cases
  # and the sentence after it was not.
  #
  # Paired for the same reason as 15 and 17: a client that always prints the
  # draft instruction passes 22 and fails 23, and a client that always prints
  # the stop instruction passes 23 and fails 22.
  #
  # RETIRES WHEN: the grant stops being scoped by participation, or hand-back
  # stops printing an instruction at all.
  if [ "$probe_ok" = "0" ]; then
    local solo_out shared_out unkeyed_out unreadable_out solo_ok=0 shared_ok=0

    solo_out=$(handback_output "$SOLO_ID" "$future")
    printf '%s\n' "$solo_out" | grep -Fq \
      "https://github.com/salmon-data-mobilization/metasalmon/compare/agent/$SOLO_ID/$HUB_AGENT_TOKEN?expand=1" ||
      solo_ok=1
    printf '%s\n' "$solo_out" | grep -Fq "Open one draft pull request" || solo_ok=1
    printf '%s\n' "$solo_out" | grep -Fq "agent-run" || solo_ok=1
    printf '%s\n' "$solo_out" | grep -Fq "STOP" && solo_ok=1
    # Added 2026-09-16 with ruling R16. This instruction used to end "Draft only:
    # never marked ready for review, never merged", which R16 made false for the
    # delegated classes: the client then forbade what the grant permitted, an
    # agent following its own tooling would have stopped at the draft, and Codex
    # would never have run. That is the same failure 22 and 23 already exist to
    # catch, pointing the other way, so it is measured the same way -- on the
    # sentence, not on the URL.
    #
    # Both greps are about the DECISION rather than the permission. The client
    # has to send the agent to the boundary, and it has to say what to do when
    # the agent cannot tell which side of it a change is on, because an
    # instruction naming only the permissive path is how a change that was
    # Brett's gets merged by delegation.
    printf '%s\n' "$solo_out" | grep -Fq "Which pull requests need Brett" || solo_ok=1
    printf '%s\n' "$solo_out" | grep -Fq "cannot tell which list" || solo_ok=1
    if [ "$solo_ok" = "0" ]; then
      assert 22 "client: handing back an item in a repository nobody but Brett has contributed to prints the compare URL and instructs one draft pull request" 0
    else
      assert 22 "client: hand-back in a solo repository instructs one draft pull request, labelled agent-run, after the compare URL" 1
      note "$(printf '%s' "$solo_out" | tail -n 6 | tr '\n' ' ')"
    fi

    # Three shared repositories, because there are three ways for a member's
    # entry to not say `true` and every one of them has to come out as shared.
    # salmon-data-standards-workshop says `solo: false`. metasalmonpy omits
    # the key. smn-data-pkg says `solo: unknown`, which is neither. The last
    # two are the ones this measures: until 2026-09-10 the client answered an
    # absent or unreadable entry from a hard-coded list of the solo members,
    # both of those repositories were on it, and so an omitted or mistyped
    # key produced the draft-pull-request instruction, the one thing a shared
    # repository forbids. HUB.md's rule is that a participation nobody has
    # stated is shared, and this is what fails if the client ever again
    # answers that question from anywhere but the entry.
    shared_out=$(handback_output "$SHARED_ID" "$future")
    unkeyed_out=$(handback_output "$UNKEYED_ID" "$future")
    unreadable_out=$(handback_output "$UNREADABLE_ID" "$future")
    printf '%s\n' "$shared_out" | grep -Fq \
      "https://github.com/salmon-data-mobilization/salmon-data-standards-workshop/compare/agent/$SHARED_ID/$HUB_AGENT_TOKEN?expand=1" ||
      shared_ok=1
    printf '%s\n' "$shared_out" | grep -Fq "STOP" || shared_ok=1
    printf '%s\n' "$shared_out" | grep -Fq "wait for Brett" || shared_ok=1
    printf '%s\n' "$shared_out" | grep -Fq "Open one draft pull request" && shared_ok=1
    printf '%s\n' "$unkeyed_out" | grep -Fq "STOP" || shared_ok=1
    printf '%s\n' "$unkeyed_out" | grep -Fq "Open one draft pull request" && shared_ok=1
    printf '%s\n' "$unreadable_out" | grep -Fq "STOP" || shared_ok=1
    printf '%s\n' "$unreadable_out" | grep -Fq "Open one draft pull request" && shared_ok=1
    if [ "$shared_ok" = "0" ]; then
      assert 23 "client: handing back an item in a repository someone else has contributed to prints the compare URL and instructs the agent to stop, draft the body in chat, and wait; so does one whose entry omits solo: or carries a value that is neither true nor false" 0
    else
      assert 23 "client: hand-back in a shared repository instructs a stop rather than a draft pull request, for solo: false, for an entry that omits the key, and for a value that is neither true nor false" 1
      note "solo: false member: $(printf '%s' "$shared_out" | tail -n 6 | tr '\n' ' ')"
      note "unkeyed member: $(printf '%s' "$unkeyed_out" | tail -n 6 | tr '\n' ' ')"
      note "solo: unknown member: $(printf '%s' "$unreadable_out" | tail -n 6 | tr '\n' ' ')"
    fi

    # -- 44 and 45 -----------------------------------------------------------
    # A shared member cannot push a work branch, so its handoff record has no
    # branch. The exact reason distinguishes that deliberate absence from a
    # malformed ordinary handoff. A child of the held tip keeps the claim and
    # proves the client did not merely print a chat instruction.
    local chat_id chat_ref chat_seed chat_tip chat_rc chat_ok=0 chat_refused=0
    for chat_id in "$CHAT_SHARED_ID" "$CHAT_UNKEYED_ID"; do
      chat_ref="refs/heads/claim/$chat_id"
      chat_seed=$(mk_commit "$CLONE_A" "claim $chat_id by $HUB_AGENT_TOKEN" \
                  "$(claim_record "$chat_id" "$HUB_AGENT_TOKEN" claim "$future")")
      push_ref "$CLONE_A" "$chat_seed" "$chat_ref" "$TMPROOT/chat.$chat_id.push"
      hub done "$chat_id" --chat >"$TMPROOT/chat.$chat_id.out" 2>&1; chat_rc=$?
      chat_tip=$(git -C "$LOCKS" rev-parse "$chat_ref" 2>/dev/null)
      [ "$chat_rc" = "0" ] || chat_ok=1
      [ "$chat_tip" != "$chat_seed" ] || chat_ok=1
      [ "$(git -C "$LOCKS" rev-parse "$chat_ref^" 2>/dev/null)" = "$chat_seed" ] || chat_ok=1
      [ "$(tip_value "$chat_ref" action)" = "handoff" ] || chat_ok=1
      [ "$(tip_value "$chat_ref" agent)" = "$HUB_AGENT_TOKEN" ] || chat_ok=1
      [ -z "$(tip_value "$chat_ref" branch)" ] || chat_ok=1
      [ "$(tip_value "$chat_ref" reason)" = "hand-back in chat" ] || chat_ok=1
      grep -Fq "handed off $chat_id in chat" "$TMPROOT/chat.$chat_id.out" || chat_ok=1
    done
    if [ "$chat_ok" = "0" ]; then
      assert 44 "client: a chat hand-back for solo false or absent appends a branchless handoff child with an explicit chat reason and keeps the claim" 0
    else
      assert 44 "client: chat hand-back did not record a branchless handoff for both shared members" 1
      note "false: $(tail -n 3 "$TMPROOT/chat.$CHAT_SHARED_ID.out" | tr '\n' ' ')"
      note "absent: $(tail -n 3 "$TMPROOT/chat.$CHAT_UNKEYED_ID.out" | tr '\n' ' ')"
    fi

    # A configured solo member, or a value the config cannot interpret, may
    # not choose the branchless path. Neither refusal may move its claim ref.
    for chat_id in "$CHAT_SOLO_ID" "$CHAT_UNKNOWN_ID"; do
      chat_ref="refs/heads/claim/$chat_id"
      chat_seed=$(mk_commit "$CLONE_A" "claim $chat_id by $HUB_AGENT_TOKEN" \
                  "$(claim_record "$chat_id" "$HUB_AGENT_TOKEN" claim "$future")")
      push_ref "$CLONE_A" "$chat_seed" "$chat_ref" "$TMPROOT/chat.$chat_id.push"
      hub done "$chat_id" --chat >"$TMPROOT/chat.$chat_id.out" 2>&1; chat_rc=$?
      [ "$chat_rc" = "$EX_FAIL" ] || chat_refused=1
      [ "$(git -C "$LOCKS" rev-parse "$chat_ref" 2>/dev/null)" = "$chat_seed" ] || chat_refused=1
      grep -Fq "only when solo is false or absent" "$TMPROOT/chat.$chat_id.out" || chat_refused=1
    done
    if [ "$chat_refused" = "0" ]; then
      assert 45 "client: chat hand-back refuses solo true and unknown without moving either held ref" 0
    else
      assert 45 "client: chat hand-back failed to refuse solo true or unknown without moving its ref" 1
      note "solo: $(tail -n 2 "$TMPROOT/chat.$CHAT_SOLO_ID.out" | tr '\n' ' ')"
      note "unknown: $(tail -n 2 "$TMPROOT/chat.$CHAT_UNKNOWN_ID.out" | tr '\n' ' ')"
    fi

    # -- 46 to 48 -----------------------------------------------------------
    # Commit freshness alone cannot authorize local repo/solo values. Each
    # refusal must preserve the held ref, while canonical shared members and
    # the existing branch handoff remain usable with unrelated/local edits.
    # RETIRES WHEN: chat handoffs no longer depend on canonical participation.
    local chat_case chat_case_rc
    for chat_case in config-unstaged config-staged config-ahead item-unstaged \
                     item-staged item-ahead item-untracked item-local-commit; do
      chat_authority_case "$chat_case" refuse; chat_case_rc=$?
      assert 46 "client: chat hand-back refuses $chat_case authority spoof and preserves the held ref" "$chat_case_rc"
    done
    chat_authority_case solo-no refuse; chat_case_rc=$?
    assert 47 "client: chat hand-back refuses committed solo:no without moving its held ref" "$chat_case_rc"
    for chat_case in shared-working-solo shared-working-item unrelated-dirt \
                     branch-config branch-item; do
      case $chat_case in branch-*) chat_authority_case "$chat_case" branch ;;
                        *) chat_authority_case "$chat_case" chat ;; esac
      chat_case_rc=$?
      assert 48 "client: canonical shared or legacy branch handoff survives $chat_case" "$chat_case_rc"
    done
  else
    skip 22 "client: hand-back in a solo repository instructs one draft pull request"
    note "$CLIENT_SKIP_REASON"
    skip 23 "client: hand-back in a shared repository instructs a stop and a wait"
    note "$CLIENT_SKIP_REASON"
    skip 44 "client: chat hand-back records a branchless handoff for shared members"
    note "$CLIENT_SKIP_REASON"
    skip 45 "client: chat hand-back refuses solo true and unknown"
    note "$CLIENT_SKIP_REASON"
    skip 46 "client: chat hand-back refuses local queue authority spoofing"
    note "$CLIENT_SKIP_REASON"
    skip 47 "client: chat hand-back refuses committed solo:no"
    note "$CLIENT_SKIP_REASON"
    skip 48 "client: canonical shared and legacy branch handoffs survive local edits"
    note "$CLIENT_SKIP_REASON"
  fi

  # -- 25 -------------------------------------------------------------------
  # HUB_LOCKS_URL is refused once locks_repo names a real repository.
  #
  # This is the control that queue/config.yaml and HUB.md both describe as the
  # thing standing between an environment variable and every claim, heartbeat,
  # release and handoff going to an arbitrary remote. Until now nothing
  # measured it. A control that two documents describe and no test exercises is
  # a claim rather than a control: the variable used to win unconditionally,
  # the fix is one `case` branch, and a later edit that dropped that branch
  # would have restored the silent redirect with every assertion here still
  # green -- because every other fixture in this file sets HUB_LOCKS_URL and
  # depends on it being obeyed.
  #
  # Three things are checked, and the third is the one that matters. The exit
  # code says the call failed; the message says it failed for this reason and
  # not because a fixture was misconfigured; and the absence of a claim ref in
  # the throwaway locks repository says the redirect did not happen. A refusal
  # that printed the right words and pushed anyway would pass the first two.
  #
  # RETIRES WHEN: the placeholder branch is deleted from resolve_locks_url and
  # HUB_LOCKS_URL stops being read at all. Then there is no override to refuse
  # and this assertion is deleted rather than adapted.
  if [ "$probe_ok" = "0" ]; then
    local refuse_out="$TMPROOT/client.refuse.out" refuse_rc=0 refuse_refs refuse_ok=0
    # Its own agent token, so this call is not stopped by something other than
    # the refusal. The shared caller token holds several live claims by now and
    # this fixture's cap is 2, so without a fresh token the call would exit 3
    # on the cap before it ever reached a push -- which is the same exit code
    # and would have made the third check below pass for the wrong reason.
    ( HUB_CACHE_DIR="$REFUSE_CACHE" HUB_LOCKS_URL="$LOCKS" \
      HUB_AGENT_TOKEN="refusetest-caller" \
        g bash "$REFUSE_CLIENT" claim "$REFUSE_ID" ) >"$refuse_out" 2>&1
    refuse_rc=$?
    [ "$refuse_rc" = "$EX_FAIL" ] || refuse_ok=1
    grep -Fq "HUB_LOCKS_URL" "$refuse_out" || refuse_ok=1
    grep -Fq "redirect" "$refuse_out" || refuse_ok=1
    refuse_refs=$(git -C "$LOCKS" for-each-ref --format='%(refname)' \
      "refs/heads/claim/$REFUSE_ID" 2>/dev/null | grep -c .)
    [ "$refuse_refs" = "0" ] || refuse_ok=1
    if [ "$refuse_ok" = "0" ]; then
      assert 25 "client: with locks_repo naming a real repository, HUB_LOCKS_URL is refused rather than obeyed, the refusal names the variable, and no claim ref is written to the remote it named" 0
    else
      assert 25 "client: HUB_LOCKS_URL is refused once locks_repo is real (rc $refuse_rc, wanted $EX_FAIL; stray claim refs $refuse_refs)" 1
      note "$(head -n 3 "$refuse_out" | tr '\n' ' ')"
    fi
  else
    skip 25 "client: HUB_LOCKS_URL is refused once locks_repo names a real repository"
    note "$CLIENT_SKIP_REASON"
  fi

  # -- 26 -------------------------------------------------------------------
  # The participation answer is printed at claim time, not only at hand-back.
  #
  # Assertions 22 and 23 check the same fact at `hub done`, and that is where it
  # was printed and nowhere else until 2026-09-10. By then the agent has done
  # the work and pushed the branch -- and in a shared member repository the
  # push is itself outside the grant, so the hand-back instruction arrived to
  # forbid something already done. A gate that fires after the gated action is
  # a report. This pair measures the same two repositories one command earlier,
  # where the answer can still change what the agent does.
  #
  # Paired with 22 and 23 for the reason those two are paired with each other:
  # a client that always prints the permissive sentence passes half of this and
  # a client that always prints the restrictive one passes the other half.
  #
  # RETIRES WHEN: the grant stops being scoped by participation, at which point
  # 22, 23 and this one are deleted together.
  if [ "$probe_ok" = "0" ]; then
    local psolo_out="$TMPROOT/client.partsolo.out" pshared_out="$TMPROOT/client.partshared.out"
    local psolo_rc=0 pshared_rc=0 part_ok=0
    ( HUB_CACHE_DIR="$PART_CACHE" HUB_AGENT_TOKEN="$PART_TOKEN" \
        g bash "$PART_CLIENT" claim "$PART_SOLO_ID" ) >"$psolo_out" 2>&1
    psolo_rc=$?
    ( HUB_CACHE_DIR="$PART_CACHE" HUB_AGENT_TOKEN="$PART_TOKEN" \
        g bash "$PART_CLIENT" claim "$PART_SHARED_ID" ) >"$pshared_out" 2>&1
    pshared_rc=$?

    [ "$psolo_rc" = "0" ] || part_ok=1
    [ "$pshared_rc" = "0" ] || part_ok=1
    # Both claims succeed, and both say which branch to use, because the
    # participation answer is advice attached to a claim rather than a refusal.
    grep -Fq "work branch: agent/$PART_SOLO_ID/$PART_TOKEN" "$psolo_out" || part_ok=1
    grep -Fq "work branch: agent/$PART_SHARED_ID/$PART_TOKEN" "$pshared_out" || part_ok=1
    # The solo repository: the agent may push that branch.
    grep -Fq "Participation:" "$psolo_out" || part_ok=1
    grep -Fq "you may push" "$psolo_out" || part_ok=1
    grep -Fq "Do not push" "$psolo_out" && part_ok=1
    # The shared one: it may not, and the sentence has to say so here rather
    # than leaving it to hand-back.
    #
    # Each phrase is matched on one line, which is not a stylistic choice: the
    # first version of this paragraph in the client merged its two branches
    # into one sentence, printed the permissive opening and the restrictive
    # remainder together, and exited 0. A grep that spans no line end is what
    # notices that, because the merged text reads as neither sentence.
    grep -Fq "Participation:" "$pshared_out" || part_ok=1
    grep -Fq "Do not push that branch" "$pshared_out" || part_ok=1
    grep -Fq "do not open a pull request" "$pshared_out" || part_ok=1
    grep -Fq "wait for him to say yes" "$pshared_out" || part_ok=1
    grep -Fq "you may push" "$pshared_out" && part_ok=1
    if [ "$part_ok" = "0" ]; then
      assert 26 "client: a claim prints the participation answer for the item's repository, permissive in a repository nobody but Brett works in and restrictive in a shared one, while the work branch is still unpushed" 0
    else
      assert 26 "client: a claim states participation at claim time, not only at hand-back (rc $psolo_rc and $pshared_rc)" 1
      note "solo: $(tail -n 5 "$psolo_out" | tr '\n' ' ')"
      note "shared: $(tail -n 5 "$pshared_out" | tr '\n' ' ')"
    fi
  else
    skip 26 "client: a claim prints the participation answer at claim time"
    note "$CLIENT_SKIP_REASON"
  fi

  # -- 43 -------------------------------------------------------------------
  # Setup advice is printed after a successful claim and on a same-agent
  # idempotent repeat. It must keep shell argument boundaries even when the
  # member checkout path contains spaces and an apostrophe. Run its git line
  # with a stub function in a subshell, so this checks parsing without ever
  # creating the suggested worktree. The client's own run must create neither
  # a worktree nor a workpad. For a later same-owner batch claim, the reuse/skip
  # advice must precede the executable setup hints, so copy-pasting does not
  # create a redundant worktree before the condition is seen.
  if [ "$probe_ok" = "0" ]; then
    local hint_out="$TMPROOT/client.hint.idempotent.out"
    local hint_args="$TMPROOT/client.hint.args" hint_expected="$TMPROOT/client.hint.expected"
    local hint_line hint_checkout="$TMPROOT/member checkout's copy"
    local hint_key="salmon-data-mobilization-metasalmon-$PART_SOLO_ID"
    local hint_branch="agent/$PART_SOLO_ID/$PART_TOKEN"
    local hint_ref="refs/heads/claim/$PART_SOLO_ID" hint_before hint_after
    local hint_wt_before hint_wt_after hint_rc=0 hint_ok=0
    hint_before=$(git -C "$LOCKS" rev-parse "$hint_ref" 2>/dev/null)
    hint_wt_before=$(git -C "$PART_REPO" worktree list --porcelain)
    ( HUB_CACHE_DIR="$PART_CACHE" HUB_AGENT_TOKEN="$PART_TOKEN" \
        g bash "$PART_CLIENT" claim "$PART_SOLO_ID" ) >"$hint_out" 2>&1
    hint_rc=$?
    hint_after=$(git -C "$LOCKS" rev-parse "$hint_ref" 2>/dev/null)
    hint_wt_after=$(git -C "$PART_REPO" worktree list --porcelain)

    [ "$hint_rc" = "0" ] || hint_ok=1
    [ "$hint_before" = "$hint_after" ] || hint_ok=1
    [ "$hint_wt_before" = "$hint_wt_after" ] || hint_ok=1
    [ "$(printf '%s\n' "$hint_wt_after" | grep -c '^worktree ')" = "1" ] || hint_ok=1
    [ ! -e "$PART_REPO/../hub-worktrees/$hint_key" ] || hint_ok=1
    [ ! -e "$PART_REPO/.hub/workpads/$PART_SOLO_ID.md" ] || hint_ok=1
    grep -Fxq "worktree key: $hint_key" "$psolo_out" || hint_ok=1
    grep -Fxq "worktree key: $hint_key" "$hint_out" || hint_ok=1
    grep -Fxq "workpad: .hub/workpads/$PART_SOLO_ID.md" "$psolo_out" || hint_ok=1
    grep -Fxq "workpad: .hub/workpads/$PART_SOLO_ID.md" "$hint_out" || hint_ok=1
    for output in "$psolo_out" "$hint_out"; do
      awk '/REUSES the lead worktree/ { reuse = NR }
           /skip/ { skip = NR }
           /^git -C .*worktree add -b/ { command = NR }
           END { exit !(reuse && skip && command && reuse <= skip && skip < command) }' \
        "$output" || hint_ok=1
    done
    hint_line=$(sed -n '/^[[:space:]]*git -C /{s/^[[:space:]]*//;p;}' "$psolo_out" | head -n 1)
    [ -n "$hint_line" ] || hint_ok=1
    if [ -n "$hint_line" ]; then
      bash -n <<<"$hint_line" || hint_ok=1
      ( MEMBER_CHECKOUT="$hint_checkout"
        MEMBER_BASE=origin/main
        git() { printf '%s\n' "$@" >"$hint_args"; }
        eval "$hint_line"
      ) || hint_ok=1
      printf '%s\n' -C "$hint_checkout" worktree add -b "$hint_branch" \
        "../hub-worktrees/$hint_key" origin/main >"$hint_expected"
      cmp -s "$hint_args" "$hint_expected" || hint_ok=1
    fi
    grep -Fq 'mkdir -p ' "$psolo_out" || hint_ok=1
    grep -Fq 'mkdir -p ' "$hint_out" || hint_ok=1
    if [ "$hint_ok" = "0" ]; then
      assert 43 "client: fresh and idempotent claim print shell-safe worktree and workpad hints without creating either" 0
    else
      assert 43 "client: successful claims print shell-safe, non-mutating setup hints (repeat rc $hint_rc, ref unchanged $([ "$hint_before" = "$hint_after" ] && echo yes || echo no))" 1
      note "fresh hint: $(grep -E 'worktree key:|workpad:|git -C |mkdir -p ' "$psolo_out" | head -n 4 | tr '\n' ' ')"
      note "repeat hint: $(grep -E 'worktree key:|workpad:|git -C |mkdir -p ' "$hint_out" | head -n 4 | tr '\n' ' ')"
    fi
  else
    skip 43 "client: fresh and idempotent claim print shell-safe, non-mutating setup hints"
    note "$CLIENT_SKIP_REASON"
  fi

  # -- 27 -------------------------------------------------------------------
  # `hub ready` and `hub claim` agree about the reclaim cap.
  #
  # HUB.md's condition 4 has two halves for an expired claim: the lease and
  # the grace have both elapsed, AND a reclaim is permitted under
  # max_reclaims_per_item_per_day. Until 2026-09-10 `hub ready` applied the
  # first half only while `hub claim` applied both, so an agent that selected
  # from the list was handed an item the client then refused with an exit 3
  # at the cap. Assertion 16's abandoned item is that item one reclaim later.
  #
  # Two refs of one shape, an expired claim followed by one reclaim whose
  # lease is equally expired, differing in one thing: when the reclaim was
  # made. Inside the rolling 24 hours it spends the fixture's cap of 1 and the
  # item must stay off the list; 30 hours ago it is outside the window, the
  # count in the window is one short of the cap, and the item must be listed.
  # The claim half is measured too, so this is about agreement rather than
  # about the list alone: the capped item's claim has to be refused for the
  # cap, and it is checked by message rather than by exit code alone because
  # this caller already holds the fixture's cap of live claims, and that
  # refusal is an exit 3 as well.
  #
  # RETIRES WHEN: the cap moves into the locks repository or reclaims stop
  # being written by the client, either of which retires the rule itself.
  local cap_ref="refs/heads/claim/$CAPPED_ID" under_ref="refs/heads/claim/$UNDERCAP_ID" cp1 cp2 up1 up2
  cp1=$(mk_commit "$CLONE_A" "claim $CAPPED_ID by agent-a" "$(claim_record "$CAPPED_ID" agent-a claim "$stale")")
  cp2=$(mk_commit "$CLONE_A" "reclaim $CAPPED_ID by agent-b" "$(claim_record "$CAPPED_ID" agent-b reclaim "$stale")" "$cp1")
  push_ref "$CLONE_A" "$cp2" "$cap_ref" "$TMPROOT/capped.out"
  up1=$(mk_commit "$CLONE_A" "claim $UNDERCAP_ID by agent-a" "$(claim_record "$UNDERCAP_ID" agent-a claim "$stale")")
  # The reclaim's commit time is what the client's window reads, so it is set
  # to 30 hours ago in a subshell, where the export cannot leak into any later
  # commit this file builds.
  up2=$(export GIT_COMMITTER_DATE="$(( $(date -u +%s) - 30 * 3600 )) +0000"
        mk_commit "$CLONE_A" "reclaim $UNDERCAP_ID by agent-b" "$(claim_record "$UNDERCAP_ID" agent-b reclaim "$stale")" "$up1")
  push_ref "$CLONE_A" "$up2" "$under_ref" "$TMPROOT/undercap.out"

  if [ "$probe_ok" = "0" ]; then
    local cap_ready="$TMPROOT/client.ready.cap.out" cap_claim="$TMPROOT/client.capped.claim.out"
    local cap_claim_rc=0 cap_ok=0
    hub ready >"$cap_ready" 2>"$TMPROOT/client.ready.cap.err"
    grep -q "^$CAPPED_ID " "$cap_ready"   && cap_ok=1   # cap spent: held
    grep -q "^$UNDERCAP_ID " "$cap_ready" || cap_ok=1   # one short of the cap: free
    hub claim "$CAPPED_ID" >"$cap_claim" 2>&1; cap_claim_rc=$?
    [ "$cap_claim_rc" = "$EX_FAIL" ] || cap_ok=1
    grep -Fq "max_reclaims_per_item_per_day" "$cap_claim" || cap_ok=1
    if [ "$cap_ok" = "0" ]; then
      assert 27 "client: ready keeps an expired claim off the list while its reclaim cap is spent, lists one whose reclaims in the window are one short of the cap, and claim refuses the capped one naming the cap" 0
    else
      assert 27 "client: ready and claim agree about the reclaim cap (capped listed $(grep -c "^$CAPPED_ID " "$cap_ready"), under-cap listed $(grep -c "^$UNDERCAP_ID " "$cap_ready"), claim rc $cap_claim_rc wanted $EX_FAIL)" 1
      note "$(grep -v '^locks repository\|^ *source:' "$cap_claim" | head -n 2 | tr '\n' ' ')"
    fi
  else
    skip 27 "client: ready and claim agree about the reclaim cap"
    note "$CLIENT_SKIP_REASON"
  fi

  # -- 28 to 30 -------------------------------------------------------------
  # The local claim lock, which serializes one agent's read, count and push
  # for the concurrency cap, and how it decides that a lock left behind is
  # abandoned. Until 2026-09-10 it decided by age: older than the client's
  # stale threshold meant dead, and a holder whose git calls under the lock
  # took longer than that -- they have no timeout, and a slow remote is enough
  # -- was broken while alive. Its own release then deleted the breaker's
  # lock. Two claims landed against a cap of one, which is the thing assertion
  # 19 says cannot happen, and a third process was let in behind them.
  #
  # Three scenarios, each run with the client sourced as a library inside a
  # subshell, so the lock functions are exercised directly with a wait of two
  # seconds rather than twenty, and so the client's own `fail`, `push_ref` and
  # `main`, and the git-environment unsets it performs at load, reach nothing
  # in this file. A live process is a sleep child of this script; a dead one
  # is a child that has already been waited for.
  #   28  a lock older than the stale threshold whose pid is alive is not
  #       broken: the waiter waits out its allowance and reports it (2), and
  #       the lock still names the holder afterwards
  #   29  a lock whose pid is dead is broken however fresh it is, and the
  #       waiter takes it (0) and records itself as the holder
  #   30  release removes only a lock this process still holds: with the pid
  #       file naming another live process, the lock is left in place
  #
  # RETIRES WHEN: the cap moves into the locks repository, which retires the
  # lock, or the lock stops recording a pid, which is this fix being undone.
  if [ "$CLIENT_PRESENT" = "1" ]; then
    local live_pid dead_pid want got
    sleep 300 & live_pid=$!
    ( : ) & dead_pid=$!
    wait "$dead_pid" 2>/dev/null

    lock_scenario live "$live_pid" yes
    want="rc=2 exists=yes holder=$live_pid"
    got=$(grep '^rc=' "$TMPROOT/lock.live.out")
    if [ "$got" = "$want" ]; then
      assert 28 "client: a claim lock older than the stale threshold whose recorded pid is alive is waited on and reported, not broken" 0
    else
      assert 28 "client: a live holder's claim lock is not broken by age (wanted '$want', got '${got:-nothing}')" 1
      note "$(grep -v '^rc=' "$TMPROOT/lock.live.out" | head -n 2 | tr '\n' ' ')"
    fi

    lock_scenario dead "$dead_pid" no
    want="rc=0 exists=yes holder=$$"
    got=$(grep '^rc=' "$TMPROOT/lock.dead.out")
    if [ "$got" = "$want" ]; then
      assert 29 "client: a fresh claim lock whose recorded pid is dead is broken and taken, and now records the taker" 0
    else
      assert 29 "client: a dead holder's claim lock is broken however fresh (wanted '$want', got '${got:-nothing}')" 1
      note "$(grep -v '^rc=' "$TMPROOT/lock.dead.out" | head -n 2 | tr '\n' ' ')"
    fi

    ( export HUB_CACHE_DIR="$TMPROOT/lock-cache-release"
      HUB_LIB=1
      . "$SOURCE_CLIENT" || exit 99
      cap_lock_acquire "lock-test-release"; rc=$?
      printf '%s\n' "$live_pid" > "$CAP_LOCK_DIR/pid"
      cap_lock_release
      printf 'rc=%s exists=%s holder=%s\n' "$rc" \
        "$([ -d "$CAP_LOCK_DIR" ] && echo yes || echo no)" "$(cat "$CAP_LOCK_DIR/pid" 2>/dev/null)"
    ) >"$TMPROOT/lock.release.out" 2>&1
    want="rc=0 exists=yes holder=$live_pid"
    got=$(grep '^rc=' "$TMPROOT/lock.release.out")
    if [ "$got" = "$want" ]; then
      assert 30 "client: releasing a claim lock that another process now holds leaves it in place rather than deleting it" 0
    else
      assert 30 "client: release removes only a lock this process still holds (wanted '$want', got '${got:-nothing}')" 1
      note "$(grep -v '^rc=' "$TMPROOT/lock.release.out" | head -n 2 | tr '\n' ' ')"
    fi

    # -- 31 -----------------------------------------------------------------
    # The break is serialized. A waiter that has decided a holder is dead must
    # not act on that decision while another breaker holds the break lock: it
    # waits out its budget and reports (2) with the lock untouched, and breaks
    # once the break lock is gone. The break lock sits beside the lock, held
    # for a few syscalls, and anything at its path holds it (a file since hub
    # item B-445, a directory before), so "held by a live process" here is
    # simply that a bare directory is there.
    ( export HUB_CACHE_DIR="$TMPROOT/lock-cache-break"
      HUB_LIB=1
      . "$SOURCE_CLIENT" || exit 99
      CAP_LOCK_WAIT_SECONDS=2
      mkdir -p "$CACHE_DIR"
      dg=$(key_digest "lock-test-break") || exit 99
      d="$CACHE_DIR/cap-$dg.lock"
      mkdir -p "$d"; printf '%s\n' "$dead_pid" > "$d/pid"
      mkdir "$d.break"
      cap_lock_acquire "lock-test-break"; rc=$?
      printf 'held rc=%s exists=%s holder=%s\n' "$rc" \
        "$([ -d "$d" ] && echo yes || echo no)" "$(cat "$d/pid" 2>/dev/null)"
      rmdir "$d.break"
      cap_lock_acquire "lock-test-break"; rc=$?
      printf 'freed rc=%s exists=%s holder=%s\n' "$rc" \
        "$([ -d "$d" ] && echo yes || echo no)" "$(cat "$d/pid" 2>/dev/null)"
    ) >"$TMPROOT/lock.break.out" 2>&1
    local held_got freed_got
    held_got=$(sed -n 's/^held //p' "$TMPROOT/lock.break.out")
    freed_got=$(sed -n 's/^freed //p' "$TMPROOT/lock.break.out")
    if [ "$held_got" = "rc=2 exists=yes holder=$dead_pid" ] && [ "$freed_got" = "rc=0 exists=yes holder=$$" ]; then
      assert 31 "client: a waiter facing a dead holder's lock leaves it alone while the break lock is held, and breaks it once the break lock is released" 0
    else
      assert 31 "client: the break is serialized by the break lock (held: '${held_got:-nothing}', freed: '${freed_got:-nothing}')" 1
      note "$(grep -v '^held \|^freed ' "$TMPROOT/lock.break.out" | head -n 2 | tr '\n' ' ')"
    fi

    # -- 32 -----------------------------------------------------------------
    # The race, run for real: two waiters, one dead-pid lock, thirty rounds,
    # and the count of rounds in which both were inside the locked region at
    # once has to be zero. Both must also get the lock in the end, one after
    # the other, or a client that simply refused everything would pass.
    local rounds=30 r=1 round overlaps=0 short=0 dg32 res_a res_b rpid_a rpid_b deadline
    dg32=$( (HUB_LIB=1; . "$SOURCE_CLIENT" >/dev/null 2>&1; key_digest lock-race) )
    while [ "$r" -le "$rounds" ]; do
      round="$TMPROOT/lockrace-$r"
      mkdir -p "$round/cache/cap-$dg32.lock"
      printf '%s\n' "$dead_pid" >"$round/cache/cap-$dg32.lock/pid"
      new_gate
      lock_racer a "$round" & rpid_a=$!
      lock_racer b "$round" & rpid_b=$!
      deadline=$((SECONDS + GATE_WAIT_SECONDS))
      while { [ ! -e "$round/cready.a" ] || [ ! -e "$round/cready.b" ]; } &&
            [ "$SECONDS" -lt "$deadline" ]; do :; done
      : >"$GATE"
      wait "$rpid_a" >/dev/null 2>&1
      wait "$rpid_b" >/dev/null 2>&1
      res_a=$(cat "$round/result.a" 2>/dev/null); res_b=$(cat "$round/result.b" 2>/dev/null)
      case "$res_a $res_b" in *overlap=1*) overlaps=$((overlaps + 1)) ;; esac
      case "$res_a" in "rc=0 overlap="*) : ;; *) short=$((short + 1)) ;; esac
      case "$res_b" in "rc=0 overlap="*) : ;; *) short=$((short + 1)) ;; esac
      r=$((r + 1))
    done
    if [ "$overlaps" = "0" ] && [ "$short" = "0" ]; then
      assert 32 "client: two waiters facing one dead holder's lock never hold it at once, over $rounds rounds, and both get it in turn" 0
    else
      assert 32 "client: two waiters facing one dead holder's lock never hold it at once ($overlaps of $rounds rounds overlapped; $short waiter runs did not get the lock)" 1
      note "last round: a '$res_a' b '$res_b'"
    fi

    # -- 33 -----------------------------------------------------------------
    # The pid write fails after the shell has created the file, which is what
    # a full disk does: mkdir needs only an inode, the redirection creates the
    # file, and the data write is what fails. Simulated by overriding printf
    # for exactly the client's pid write, so it works the same as root and
    # without a filesystem to fill. The lock this process just created must
    # not survive its own failure to record itself.
    ( export HUB_CACHE_DIR="$TMPROOT/lock-cache-nospace"
      HUB_LIB=1
      . "$SOURCE_CLIENT" || exit 99
      printf() {
        if [ "${1:-}" = '%s\n' ] && [ "${2:-}" = "$$" ]; then return 1; fi
        command printf "$@"
      }
      cap_lock_acquire "lock-test-nospace"; rc=$?
      unset -f printf
      printf 'rc=%s exists=%s\n' "$rc" "$([ -d "$CAP_LOCK_DIR" ] && echo yes || echo no)"
    ) >"$TMPROOT/lock.nospace.out" 2>&1
    got=$(grep '^rc=' "$TMPROOT/lock.nospace.out")
    if [ "$got" = "rc=1 exists=no" ]; then
      assert 33 "client: a pid write that fails after creating the file leaves no lock directory behind, and the call reports it could not take the lock" 0
    else
      assert 33 "client: a failed pid write leaves no lock behind (wanted 'rc=1 exists=no', got '${got:-nothing}')" 1
    fi

    # -- 34 -----------------------------------------------------------------
    # A refused rename charges the wait budget. The client that had the defect
    # looped straight back with no sleep and no count, so this is run under
    # the watchdog and a 124 is that spin.
    local refused_rc=0
    run_with_timeout 10 lock_refused_scenario >"$TMPROOT/lock.refused.out" 2>"$TMPROOT/lock.refused.err"
    refused_rc=$?
    got=$(grep '^rc=' "$TMPROOT/lock.refused.out")
    if [ "$refused_rc" != "124" ] && [ "$got" = "rc=2 exists=yes holder=$dead_pid" ]; then
      assert 34 "client: a dead holder's lock whose rename is refused is waited out and reported within the budget, with the lock untouched, rather than spun on" 0
    else
      assert 34 "client: a refused rename returns within the budget (watchdog rc $refused_rc, wanted 'rc=2 exists=yes holder=$dead_pid', got '${got:-nothing}'; $(grep -c breaking "$TMPROOT/lock.refused.err") break messages)" 1
    fi

    # -- 49 -----------------------------------------------------------------
    # Neither lock may take mkdir's word that this process created the
    # directory (hub item B-445). From 2026-10-23, when the hosted runners
    # moved to the ubuntu-26.04 image, 19 failed as "rc 0 and 0, claim refs 2"
    # on about a third of runs, under three git versions, and on none before.
    # That image's mkdir is the Rust coreutils, which up to 0.10.0 reports
    # success when it loses the race to create a directory, so two claims
    # released together could both take the claim lock, and two breakers the
    # break lock. That window is microseconds wide, which is why 19 caught it
    # only sometimes and why this does not wait for it: each scenario has mkdir
    # report success for the one lock path it names, and a lock somebody else
    # holds must still be waited on.
    #   lock   the claim lock records a live holder: the waiter waits out its
    #          allowance and reports it (2), and the lock still names the holder
    #   break  the claim lock's holder is dead and the break lock is held: the
    #          waiter breaks nothing, waits and reports (2)
    # The note after it names this machine's own mkdir, so that a run log says
    # which one the real race in 19 ran against.
    # RETIRES WHEN: the lock leaves the local filesystem, which retires the
    # mutex and this with it.
    local liar_lock liar_break mkdir_id
    lock_liar_scenario lock "$live_pid" lock
    lock_liar_scenario break "$dead_pid" break
    liar_lock=$(grep '^rc=' "$TMPROOT/lock.liar-lock.out")
    liar_break=$(grep '^rc=' "$TMPROOT/lock.liar-break.out")
    if [ "$liar_lock" = "rc=2 exists=yes holder=$live_pid" ] &&
       [ "$liar_break" = "rc=2 exists=yes holder=$dead_pid" ]; then
      assert 49 "client: a mkdir that reports success for a directory it did not create takes neither the claim lock from a live holder nor the break lock from another breaker" 0
    else
      assert 49 "client: neither lock trusts mkdir's exit status (lock: '${liar_lock:-nothing}', wanted 'rc=2 exists=yes holder=$live_pid'; break: '${liar_break:-nothing}', wanted 'rc=2 exists=yes holder=$dead_pid')" 1
      note "$(grep -hv '^rc=' "$TMPROOT/lock.liar-lock.out" "$TMPROOT/lock.liar-break.out" | head -n 2 | tr '\n' ' ')"
    fi
    mkdir_id=$(mkdir --version 2>/dev/null | head -n 1)
    note "this machine's mkdir: ${mkdir_id:-one that does not answer --version}"

    kill "$live_pid" >/dev/null 2>&1
    wait "$live_pid" >/dev/null 2>&1
  else
    skip 28 "client: a live holder's claim lock is not broken by age"
    note "$CLIENT_SKIP_REASON"
    skip 29 "client: a dead holder's claim lock is broken however fresh"
    note "$CLIENT_SKIP_REASON"
    skip 30 "client: release removes only a lock this process still holds"
    note "$CLIENT_SKIP_REASON"
    skip 31 "client: the break is serialized by the break lock"
    note "$CLIENT_SKIP_REASON"
    skip 32 "client: two waiters facing one dead holder's lock never hold it at once"
    note "$CLIENT_SKIP_REASON"
    skip 33 "client: a failed pid write leaves no lock behind"
    note "$CLIENT_SKIP_REASON"
    skip 34 "client: a refused rename returns within the budget"
    note "$CLIENT_SKIP_REASON"
    skip 49 "client: neither lock trusts mkdir's exit status"
    note "$CLIENT_SKIP_REASON"
  fi

  # -- 35 to 40 -------------------------------------------------------------
  # Which checkout the queue is read from (hub item B-187).
  #
  # The client reads queue/ from the checkout it sits in, and the queue is the
  # default branch on origin. On 2026-09-16 four agents were sent to run claim
  # in a checkout 67 commits behind, and for two of them the item file was not
  # in that tree at all: claim answered "no queue item", true of the tree and
  # false of the queue, and the agents reported the items missing rather than
  # the checkout stale. 35 is the retirement condition read literally: claim,
  # against an item that exists on origin/main and not in the working tree,
  # names staleness rather than absence.
  #
  # Each was run RED against the client as it stood before B-187, with
  # HUB_CLIENT pointing this file at a copy of it, and GREEN against the fix;
  # both runs are in the item's workpad.
  #
  # RETIRES WHEN: the client reads the queue from origin's default branch rather
  # than from a working tree. There is then no checkout to be stale, and 35 to
  # 40 go with the check.
  if [ "$probe_ok" = "0" ]; then
    local st_out st_rc st_ok st_refs

    # -- 35 -----------------------------------------------------------------
    # The reported defect. The item is on origin only. The refusal has to say
    # that the checkout is stale, by how much and against which branch, and
    # that the item exists; and it must not say "no queue item", which is the
    # sentence that sent four agents the wrong way. It is refused before any
    # push, so no claim ref may exist for the item afterwards.
    st_out="$TMPROOT/client.stale.new.out"; st_ok=0
    fixture_hub "$STALE_CLIENT" "$STALE_CACHE" "$STALE_TOKEN" claim "$STALE_NEW_ID" >"$st_out" 2>&1
    st_rc=$?
    [ "$st_rc" = "$EX_FAIL" ] || st_ok=1
    grep -Fq "STALE CHECKOUT" "$st_out" || st_ok=1
    grep -Fq "(branch main, at " "$st_out" || st_ok=1
    grep -Fq "is 1 commit behind origin/main" "$st_out" || st_ok=1
    grep -Fq "$STALE_NEW_ID is not in this checkout, and it IS on origin/main" "$st_out" || st_ok=1
    grep -Fq "no queue item" "$st_out" && st_ok=1
    st_refs=$(git -C "$LOCKS" for-each-ref --format='%(refname)' "refs/heads/claim/$STALE_NEW_ID" 2>/dev/null | grep -c .)
    [ "$st_refs" = "0" ] || st_ok=1
    if [ "$st_ok" = "0" ]; then
      assert 35 "client: claim, in a checkout one commit behind origin/main, of an item on origin and not in the tree, refuses naming staleness, the distance and both branches rather than absence, and writes no claim ref" 0
    else
      assert 35 "client: claim from a stale checkout names staleness rather than absence (rc $st_rc, wanted $EX_FAIL; claim refs $st_refs)" 1
      note "$(head -n 3 "$st_out" | tr '\n' ' ')"
    fi

    # -- 36 -----------------------------------------------------------------
    # The same checkout, and the item it still reads as ready that origin has
    # closed. The client before B-187 claimed it, because every answer it read
    # from the tree said yes: a claim on finished work, with nothing anywhere
    # saying so. Refused, with both states named, and no claim ref.
    st_out="$TMPROOT/client.stale.closed.out"; st_ok=0
    fixture_hub "$STALE_CLIENT" "$STALE_CACHE" "$STALE_TOKEN" claim "$STALE_DONE_ID" >"$st_out" 2>&1
    st_rc=$?
    [ "$st_rc" = "$EX_FAIL" ] || st_ok=1
    grep -Fq "STALE CHECKOUT" "$st_out" || st_ok=1
    grep -Fq "$STALE_DONE_ID is in state 'ready' here and 'done' on origin/main" "$st_out" || st_ok=1
    st_refs=$(git -C "$LOCKS" for-each-ref --format='%(refname)' "refs/heads/claim/$STALE_DONE_ID" 2>/dev/null | grep -c .)
    [ "$st_refs" = "0" ] || st_ok=1
    if [ "$st_ok" = "0" ]; then
      assert 36 "client: claim, in the same checkout, of an item it reads as ready and origin/main has closed, refuses naming both states, and writes no claim ref" 0
    else
      assert 36 "client: claim from a stale checkout refuses an item origin has closed (rc $st_rc, wanted $EX_FAIL; claim refs $st_refs)" 1
      note "$(head -n 3 "$st_out" | tr '\n' ' ')"
    fi

    # -- 37 -----------------------------------------------------------------
    # ready, ready --set and doctor in the same checkout. ready used to succeed
    # there, listing the tree's items with nothing to say they were not the
    # queue's, which is worse than failing because nothing about the output
    # looked wrong. It now refuses and lists nothing. ready --set, asked to
    # print the promotion of the item the checkout has never heard of, used to
    # answer "no queue item" like claim did; it now refuses the same way claim
    # does and prints no edit. doctor fails. The other half of the pair is 16
    # and 27, where ready lists from a checkout that is current: a client that
    # refused every listing passes this and fails those.
    local rd_out="$TMPROOT/client.stale.ready.out" rd_err="$TMPROOT/client.stale.ready.err"
    local rs_out="$TMPROOT/client.stale.set.out" rs_err="$TMPROOT/client.stale.set.err"
    local dr_out="$TMPROOT/client.stale.doctor.out" rd_rc rs_rc dr_rc
    st_ok=0
    fixture_hub "$STALE_CLIENT" "$STALE_CACHE" "$STALE_TOKEN" ready >"$rd_out" 2>"$rd_err"; rd_rc=$?
    fixture_hub "$STALE_CLIENT" "$STALE_CACHE" "$STALE_TOKEN" \
      ready --set "$STALE_NEW_ID" >"$rs_out" 2>"$rs_err"; rs_rc=$?
    fixture_hub "$STALE_CLIENT" "$STALE_CACHE" "$STALE_TOKEN" doctor >"$dr_out" 2>&1; dr_rc=$?
    [ "$rd_rc" = "$EX_FAIL" ] || st_ok=1
    [ -s "$rd_out" ] && st_ok=1
    grep -Fq "STALE CHECKOUT" "$rd_err" || st_ok=1
    grep -Fq "is 1 commit behind origin/main" "$rd_err" || st_ok=1
    [ "$rs_rc" = "$EX_FAIL" ] || st_ok=1
    [ -s "$rs_out" ] && st_ok=1
    grep -Fq "STALE CHECKOUT" "$rs_err" || st_ok=1
    grep -Fq "$STALE_NEW_ID is not in this checkout, and it IS on origin/main" "$rs_err" || st_ok=1
    grep -Fq "no queue item" "$rs_err" && st_ok=1
    [ "$dr_rc" = "$EX_FAIL" ] || st_ok=1
    grep -Fq "FAIL  STALE CHECKOUT" "$dr_out" || st_ok=1
    if [ "$st_ok" = "0" ]; then
      assert 37 "client: in a stale checkout, ready refuses and lists nothing, ready --set refuses an item that is only on origin and prints no edit, both naming staleness and the distance, and doctor fails on it" 0
    else
      assert 37 "client: ready and ready --set refuse and doctor fails in a stale checkout (ready rc $rd_rc listed $(grep -c . "$rd_out") lines; ready --set rc $rs_rc printed $(grep -c . "$rs_out") lines; doctor rc $dr_rc)" 1
      note "ready: $(head -n 2 "$rd_err" | tr '\n' ' ')"
      note "ready --set: $(head -n 2 "$rs_err" | tr '\n' ' ')"
      note "doctor: $(grep -m1 '^FAIL' "$dr_out" | tr '\n' ' ')"
    fi

    # -- 38 -----------------------------------------------------------------
    # The bootstrap failure, the part of B-187 no client can fix from inside: a
    # checkout older than the check carries a client that does not ask, and it
    # answers "no queue item" exactly as before. So the answer has to come from
    # a client newer than that checkout, before anybody runs the checkout's own.
    # That is `hub fresh PATH`, run here by the main fixture's client against a
    # checkout whose scripts/hub is a sentinel. It has to name the staleness,
    # the distance and both branches, exit 3, and leave the sentinel unrun.
    # Paired inside the assertion: the same command answers 0 for its own
    # checkout, which is current, and 3 for the two named together, so a client
    # that called everything stale fails here as well.
    local fr_out="$TMPROOT/client.fresh.out" fs_out="$TMPROOT/client.fresh.self.out" fr_rc fs_rc fb_rc
    st_ok=0
    rm -f "$PREDATES_MARKER"
    hub fresh "$PREDATES_REPO" >"$fr_out" 2>&1; fr_rc=$?
    hub fresh >"$fs_out" 2>&1; fs_rc=$?
    hub fresh "$FIXTURE_REPO" "$PREDATES_REPO" >/dev/null 2>&1; fb_rc=$?
    [ "$fr_rc" = "$EX_FAIL" ] || st_ok=1
    grep -Fq "STALE CHECKOUT" "$fr_out" || st_ok=1
    grep -Fq "predates-fixture-repo (branch main, at " "$fr_out" || st_ok=1
    grep -Fq "is 1 commit behind origin/main" "$fr_out" || st_ok=1
    [ -e "$PREDATES_MARKER" ] && st_ok=1
    [ "$fs_rc" = "0" ] || st_ok=1
    grep -Fq "current: " "$fs_out" || st_ok=1
    [ "$fb_rc" = "$EX_FAIL" ] || st_ok=1
    if [ "$st_ok" = "0" ]; then
      assert 38 "client: fresh, asked about a checkout one commit behind whose own client is too old to know the question, names staleness, the distance and both branches without running that client, and answers 0 for a current checkout and 3 when either of two is stale" 0
    else
      assert 38 "client: fresh names a stale checkout it is not part of (rc $fr_rc wanted $EX_FAIL; own checkout rc $fs_rc wanted 0; both rc $fb_rc wanted $EX_FAIL; sentinel ran: $([ -e "$PREDATES_MARKER" ] && echo yes || echo no))" 1
      note "$(head -n 2 "$fr_out" | tr '\n' ' ')"
    fi

    # -- 39 -----------------------------------------------------------------
    # The two commands staleness must not stop. A heartbeat records this
    # agent's own claim, and a lease must never be lost to a merge that has
    # nothing to do with it. A hand-back records its branch whatever the queue
    # says, and warns, because the compare URL and the instruction it prints
    # after are read from the checkout. An agent's worktree is routinely behind
    # by the time it hands back, since other work merges while it works, so a
    # done that refused would strand finished work. Both still check where the
    # push goes; this fixture's routing is origin's, and 41 is the checkout
    # whose routing is not. (This comment said a heartbeat "reads no queue
    # file" until Codex's first review of pull request 156 pointed out that it
    # reads queue/config.yaml for exactly that routing.)
    local held_ref="refs/heads/claim/$STALE_HELD_ID" held_seed
    local bt_out="$TMPROOT/client.stale.beat.out" dn_out="$TMPROOT/client.stale.handback.out" bt_rc dn_rc
    st_ok=0
    held_seed=$(mk_commit "$CLONE_A" "claim $STALE_HELD_ID by $STALE_TOKEN" \
                 "$(claim_record "$STALE_HELD_ID" "$STALE_TOKEN" claim "$future")")
    push_ref "$CLONE_A" "$held_seed" "$held_ref" "$TMPROOT/stale.held.push"
    fixture_hub "$STALE_CLIENT" "$STALE_CACHE" "$STALE_TOKEN" beat "$STALE_HELD_ID" >"$bt_out" 2>&1; bt_rc=$?
    fixture_hub "$STALE_CLIENT" "$STALE_CACHE" "$STALE_TOKEN" \
      done "$STALE_HELD_ID" --branch "agent/$STALE_HELD_ID/$STALE_TOKEN" >"$dn_out" 2>&1; dn_rc=$?
    [ "$bt_rc" = "0" ] || st_ok=1
    grep -Fq "STALE" "$bt_out" && st_ok=1
    [ "$dn_rc" = "0" ] || st_ok=1
    grep -Fq "handed off $STALE_HELD_ID" "$dn_out" || st_ok=1
    grep -Fq "STALE CHECKOUT" "$dn_out" || st_ok=1
    grep -Fq "not from the queue" "$dn_out" || st_ok=1
    [ "$(tip_value "$held_ref" action)" = "handoff" ] || st_ok=1
    if [ "$st_ok" = "0" ]; then
      assert 39 "client: in a stale checkout, beat renews a held lease without asking, and done hands back and records the handoff while warning that what it prints is read from a stale checkout" 0
    else
      assert 39 "client: beat and done are not stopped by a stale checkout (beat rc $bt_rc, done rc $dn_rc, tip $(tip_value "$held_ref" action))" 1
      note "beat: $(head -n 3 "$bt_out" | tr '\n' ' ')"
      note "done: $(grep -v '^locks repository\|^ *source:' "$dn_out" | head -n 3 | tr '\n' ' ')"
    fi

    # -- 40 -----------------------------------------------------------------
    # A queue that is not in a checkout at all, which is what every fixture in
    # this file was until B-187. Whether it is the queue cannot be told, and
    # two commands answer that differently on purpose. claim refuses, because
    # it writes and this is its precondition, the same rule the concurrency cap
    # follows. ready lists with a warning, as it does when the locks repository
    # cannot be read, because the claim that follows it refuses honestly.
    local ng_out="$TMPROOT/client.nogit.claim.out" ng_ready="$TMPROOT/client.nogit.ready.out"
    local ng_err="$TMPROOT/client.nogit.ready.err" ng_rc ng_rrc ng_refs
    st_ok=0
    fixture_hub "$NOGIT_CLIENT" "$NOGIT_CACHE" "$NOGIT_TOKEN" claim "$NOGIT_ID" >"$ng_out" 2>&1; ng_rc=$?
    fixture_hub "$NOGIT_CLIENT" "$NOGIT_CACHE" "$NOGIT_TOKEN" ready >"$ng_ready" 2>"$ng_err"; ng_rrc=$?
    ng_refs=$(git -C "$LOCKS" for-each-ref --format='%(refname)' "refs/heads/claim/$NOGIT_ID" 2>/dev/null | grep -c .)
    [ "$ng_rc" = "$EX_FAIL" ] || st_ok=1
    grep -Fq "cannot tell whether the checkout" "$ng_out" || st_ok=1
    [ "$ng_refs" = "0" ] || st_ok=1
    [ "$ng_rrc" = "0" ] || st_ok=1
    grep -q "^$NOGIT_ID " "$ng_ready" || st_ok=1
    grep -Fq "cannot tell whether the checkout" "$ng_err" || st_ok=1
    if [ "$st_ok" = "0" ]; then
      assert 40 "client: a queue in a directory that is not a git checkout cannot be compared with origin, so claim refuses naming why and writes no claim ref, while ready lists it with a warning" 0
    else
      assert 40 "client: an uncomparable queue refuses a claim and lists with a warning (claim rc $ng_rc wanted $EX_FAIL, claim refs $ng_refs; ready rc $ng_rrc wanted 0)" 1
      note "claim: $(head -n 2 "$ng_out" | tr '\n' ' ')"
      note "ready: $(head -n 2 "$ng_err" | tr '\n' ' ')"
    fi

    # -- 41 -----------------------------------------------------------------
    # Where a push goes, which Codex's first review of pull request 156 found
    # the first version of this change had left to the checkout. beat, release
    # and done go ahead from a stale checkout on purpose (39), so each has to
    # check the one thing a push cannot take from one: that locks_repo and
    # claim_ref_prefix here are the ones origin names. The item is held under
    # the old prefix by this fixture's token, and all three commands are asked
    # from the stale checkout, then beat again from the current checkout with
    # the old prefix edited back in. Every one must exit 3 naming the routing,
    # and the claim ref must be exactly as seeded afterwards, with nothing
    # created under the new prefix either: a refusal that printed the right
    # words and pushed anyway would pass the first half. Paired with 39, where
    # the routing matches and the same commands go ahead.
    local rt_ref="${ROUTE_OLD_PREFIX}$ROUTE_ID" rt_seed rt_ok=0 rt_c rt_rc rt_moved
    local rt_edited_client="$ROUTE_EDITED/scripts/hub"
    rt_seed=$(mk_commit "$CLONE_A" "claim $ROUTE_ID by $ROUTE_TOKEN" \
               "$(claim_record "$ROUTE_ID" "$ROUTE_TOKEN" claim "$future")")
    push_ref "$CLONE_A" "$rt_seed" "$rt_ref" "$TMPROOT/route.seed.push"
    for rt_c in beat release done edited-beat; do
      case $rt_c in
        beat)        fixture_hub "$ROUTE_CLIENT" "$ROUTE_CACHE" "$ROUTE_TOKEN" beat "$ROUTE_ID" ;;
        release)     fixture_hub "$ROUTE_CLIENT" "$ROUTE_CACHE" "$ROUTE_TOKEN" release "$ROUTE_ID" routing test ;;
        done)        fixture_hub "$ROUTE_CLIENT" "$ROUTE_CACHE" "$ROUTE_TOKEN" \
                       done "$ROUTE_ID" --branch "agent/$ROUTE_ID/$ROUTE_TOKEN" ;;
        edited-beat) fixture_hub "$rt_edited_client" "$ROUTE_CACHE" "$ROUTE_TOKEN" beat "$ROUTE_ID" ;;
      esac >"$TMPROOT/client.route.$rt_c.out" 2>&1
      rt_rc=$?
      [ "$rt_rc" = "$EX_FAIL" ] || rt_ok=1
      grep -Fq "ROUTING MISMATCH: claim_ref_prefix" "$TMPROOT/client.route.$rt_c.out" || rt_ok=1
      [ "$(git -C "$LOCKS" rev-parse "$rt_ref" 2>/dev/null)" = "$rt_seed" ] || rt_ok=1
      [ "$rt_ok" = "0" ] || break
    done
    rt_moved=$(git -C "$LOCKS" for-each-ref --format='%(refname)' "${ROUTE_NEW_PREFIX}" 2>/dev/null | grep -c .)
    [ "$rt_moved" = "0" ] || rt_ok=1
    if [ "$rt_ok" = "0" ]; then
      assert 41 "client: beat, release and done from a checkout whose claim_ref_prefix origin has since moved, and beat from a current checkout with the old prefix edited in, each refuse naming the routing, and the claim ref is untouched with nothing created under either prefix" 0
    else
      assert 41 "client: every command that pushes refuses when its routing is not origin's (stopped at $rt_c: rc $rt_rc wanted $EX_FAIL; claim ref $(git -C "$LOCKS" rev-parse --short "$rt_ref" 2>/dev/null) seeded $(git -C "$LOCKS" rev-parse --short "$rt_seed" 2>/dev/null); refs under the new prefix $rt_moved)" 1
      note "$(grep -v '^locks repository\|^ *source:' "$TMPROOT/client.route.$rt_c.out" | head -n 2 | tr '\n' ' ')"
    fi
  else
    skip 35 "client: claim from a stale checkout names staleness rather than absence"
    note "$CLIENT_SKIP_REASON"
    skip 36 "client: claim from a stale checkout refuses an item origin has closed"
    note "$CLIENT_SKIP_REASON"
    skip 37 "client: ready and ready --set refuse and doctor fails in a stale checkout"
    note "$CLIENT_SKIP_REASON"
    skip 38 "client: fresh names a stale checkout it is not part of"
    note "$CLIENT_SKIP_REASON"
    skip 39 "client: beat and done are not stopped by a stale checkout"
    note "$CLIENT_SKIP_REASON"
    skip 40 "client: an uncomparable queue refuses a claim and lists with a warning"
    note "$CLIENT_SKIP_REASON"
    skip 41 "client: every command that pushes refuses when its routing is not origin's"
    note "$CLIENT_SKIP_REASON"
  fi

  # -- 50 and 51 ------------------------------------------------------------
  # An orchestrating session claims for its workers by committing `state:
  # claimed` to origin's default branch, then reading the locks repository
  # (HUB.md, "Orchestrated work"). A claim that read the item as ready before
  # that commit landed and pushed after the orchestrator looked would hold an
  # item a worker is on, so the client asks origin again once its own claim is
  # in. The fixture's hook lands the commit at exactly that moment.
  #
  # 50: the commit moves the item to claimed. The claim must exit as a lost
  # race, say why, and leave a release record on top of its own claim, so the
  # item is not held. 51: origin moves at the same moment with a commit that
  # leaves the item ready, and the claim must stand; a client that released on
  # any movement of origin passes 50 and fails here.
  #
  # 50 was run RED against the client before this change, with HUB_CLIENT
  # pointing this file at a copy of it: it exited 0 and kept the claim.
  #
  # RETIRES WHEN: confirm_ready_after_claim retires in the client.
  if [ "$probe_ok" = "0" ]; then
    local or_out or_rc or_ok or_act or_parent
    or_out="$TMPROOT/client.orch.dispatch.out"; or_ok=0
    ( export HUB_LOCKS_URL="$ORCH_LOCKS"
      fixture_hub "$ORCH_CLIENT" "$ORCH_CACHE" "$ORCH_TOKEN" claim "$ORCH_ID" ) >"$or_out" 2>&1
    or_rc=$?
    or_act=$(git -C "$ORCH_LOCKS" show "refs/heads/claim/$ORCH_ID:claim.yaml" 2>/dev/null | awk -F': ' '$1 == "action" { print $2 }')
    or_parent=$(git -C "$ORCH_LOCKS" show "refs/heads/claim/$ORCH_ID^:claim.yaml" 2>/dev/null | awk -F': ' '$1 == "action" { print $2 }')
    [ "$or_rc" = "$EX_RACE" ] || or_ok=1
    [ -e "$TMPROOT/orch-hook.dispatch" ] || or_ok=1
    grep -Fq "moved $ORCH_ID to state 'claimed' while this claim was being pushed" "$or_out" || or_ok=1
    grep -Fq "The claim was released." "$or_out" || or_ok=1
    [ "$or_act" = "release" ] || or_ok=1
    [ "$or_parent" = "claim" ] || or_ok=1
    if [ "$or_ok" = "0" ]; then
      assert 50 "client: a claim whose item origin moves to claimed between its read and its push is released on top of itself and exits as a lost race, naming the state" 0
    else
      assert 50 "client: a claim the queue overtook during its push is released (rc $or_rc wanted $EX_RACE; tip ${or_act:-none} on ${or_parent:-none}; hook ran $([ -e "$TMPROOT/orch-hook.dispatch" ] && echo yes || echo no))" 1
      note "$(grep -v '^locks repository\|^ *source:' "$or_out" | head -n 3 | tr '\n' ' ')"
    fi

    # The checkout has to contain origin's new tip again before the control,
    # or the control would measure the staleness refusal instead.
    g git -C "$ORCH_REPO" pull -q --ff-only origin main >/dev/null 2>&1
    or_out="$TMPROOT/client.orch.control.out"; or_ok=0
    ( export HUB_LOCKS_URL="$ORCH_LOCKS"
      fixture_hub "$ORCH_CLIENT" "$ORCH_CACHE" "$ORCH_TOKEN" claim "$ORCH_CTRL_ID" ) >"$or_out" 2>&1
    or_rc=$?
    or_act=$(git -C "$ORCH_LOCKS" show "refs/heads/claim/$ORCH_CTRL_ID:claim.yaml" 2>/dev/null | awk -F': ' '$1 == "action" { print $2 }')
    [ "$or_rc" = "0" ] || or_ok=1
    [ -e "$TMPROOT/orch-hook.unrelated" ] || or_ok=1
    [ "$or_act" = "claim" ] || or_ok=1
    grep -Fq "The claim was released." "$or_out" && or_ok=1
    if [ "$or_ok" = "0" ]; then
      assert 51 "client: a claim during which origin moves and the item stays ready is kept" 0
    else
      assert 51 "client: a claim during an unrelated move of origin is kept (rc $or_rc wanted 0; tip ${or_act:-none}; hook ran $([ -e "$TMPROOT/orch-hook.unrelated" ] && echo yes || echo no))" 1
      note "$(grep -v '^locks repository\|^ *source:' "$or_out" | head -n 3 | tr '\n' ' ')"
    fi
  else
    skip 50 "client: a claim the queue overtook during its push is released"
    note "$CLIENT_SKIP_REASON"
    skip 51 "client: a claim during an unrelated move of origin is kept"
    note "$CLIENT_SKIP_REASON"
  fi

  # -- 24 -------------------------------------------------------------------
  local head_after status_after refs_after untouched=1
  head_after=$(git -C "$REPO_ROOT" rev-parse HEAD 2>/dev/null)
  status_after=$(git -C "$REPO_ROOT" status --porcelain 2>/dev/null)
  refs_after=$(git -C "$REPO_ROOT" for-each-ref --format='%(refname) %(objectname)' 2>/dev/null)
  if [ "$head_after" = "$REPO_HEAD_BEFORE" ] &&
     [ "$status_after" = "$REPO_STATUS_BEFORE" ] &&
     [ "$refs_after" = "$REPO_REFS_BEFORE" ]; then
    untouched=0
  fi
  assert 24 "the repository under test has the same HEAD, working tree and refs as before the run" "$untouched"

  # ------------------------------------------------------------- summary ---
  say ""
  local verdict="PASS" tail_note=""
  if [ "$n_fail" -gt 0 ]; then
    verdict="FAIL"
  elif [ "$n_skip" -gt 0 ] && [ "$REQUIRE_CLIENT" = "1" ]; then
    verdict="FAIL"
  elif [ "$n_skip" -gt 0 ]; then
    tail_note="  (skips are tolerated until scripts/hub is committed; set HUB_TEST_REQUIRE_CLIENT=1 then)"
  fi
  printf 'RESULT %s  passed %d  failed %d  skipped %d%s\n' \
    "$verdict" "$n_pass" "$n_fail" "$n_skip" "$tail_note"

  [ "$verdict" = "PASS" ] && return 0
  return 1
}

main "$@"
