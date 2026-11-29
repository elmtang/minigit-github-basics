# Integration test for `minigit init` (TEST-1).
# Runs the real built minigit program, the same way a user would, and checks
# every case from docs/storage-format.md. CTest passes:
#   -DMINIGIT=<path to the minigit program>  -DWORK_DIR=<scratch folder>

if(NOT MINIGIT OR NOT WORK_DIR)
    message(FATAL_ERROR "MINIGIT and WORK_DIR must be set")
endif()

# Runs minigit with the given arguments inside DIR and stores the results.
function(run_minigit DIR)
    execute_process(
        COMMAND "${MINIGIT}" ${ARGN}
        WORKING_DIRECTORY "${DIR}"
        RESULT_VARIABLE result
        OUTPUT_VARIABLE out
        ERROR_VARIABLE err)
    set(RESULT "${result}" PARENT_SCOPE)
    set(OUT "${out}" PARENT_SCOPE)
    set(ERR "${err}" PARENT_SCOPE)
endfunction()

function(expect CONDITION_TEXT)
    message(FATAL_ERROR "FAILED: ${CONDITION_TEXT}\n  exit code: ${RESULT}\n  stdout: ${OUT}\n  stderr: ${ERR}")
endfunction()

set(project "${WORK_DIR}/project")
file(REMOVE_RECURSE "${WORK_DIR}")
file(MAKE_DIRECTORY "${project}")
file(WRITE "${project}/notes.txt" "hello\n")

# 1. Empty folder: creates .minigit exactly as the storage format says
run_minigit("${project}" init)
if(NOT RESULT EQUAL 0)
    expect("first init should exit 0")
endif()
if(NOT OUT MATCHES "Initialized empty MiniGit repository")
    expect("first init should print the success message")
endif()
foreach(dir .minigit .minigit/stage .minigit/commits)
    if(NOT IS_DIRECTORY "${project}/${dir}")
        expect("${dir} should be a folder")
    endif()
endforeach()
foreach(f .minigit/HEAD .minigit/index.txt)
    if(NOT EXISTS "${project}/${f}" OR IS_DIRECTORY "${project}/${f}")
        expect("${f} should be a file")
    endif()
    file(SIZE "${project}/${f}" size)
    if(NOT size EQUAL 0)
        expect("${f} should be empty after init")
    endif()
endforeach()
file(READ "${project}/notes.txt" notes)
if(NOT notes STREQUAL "hello\n")
    expect("init should not change project files")
endif()
message(STATUS "PASS: init in an empty folder")

# 2. Valid repository already there: prints a message, exits 0, changes nothing
file(WRITE "${project}/.minigit/HEAD" "1")
run_minigit("${project}" init)
if(NOT RESULT EQUAL 0)
    expect("init on a valid repository should exit 0")
endif()
if(NOT OUT MATCHES "already exists")
    expect("init on a valid repository should print that it already exists")
endif()
file(READ "${project}/.minigit/HEAD" head)
if(NOT head STREQUAL "1")
    expect("init on a valid repository should not change HEAD")
endif()
message(STATUS "PASS: init on a valid repository")

# 3. Damaged .minigit (HEAD missing): prints Error:, exits 1, recreates nothing
file(REMOVE "${project}/.minigit/HEAD")
run_minigit("${project}" init)
if(NOT RESULT EQUAL 1)
    expect("init on a damaged .minigit should exit 1")
endif()
if(NOT ERR MATCHES "^Error: ")
    expect("init on a damaged .minigit should print Error:")
endif()
if(EXISTS "${project}/.minigit/HEAD")
    expect("init on a damaged .minigit should not recreate HEAD")
endif()
message(STATUS "PASS: init on a damaged .minigit")

# 4. Unknown command: prints Error:, exits 1
run_minigit("${project}" status)
if(NOT RESULT EQUAL 1 OR NOT ERR MATCHES "^Error: ")
    expect("an unknown command should print Error: and exit 1")
endif()
message(STATUS "PASS: unknown command")

# 5. No command: prints Error:, exits 1
run_minigit("${project}")
if(NOT RESULT EQUAL 1 OR NOT ERR MATCHES "^Error: ")
    expect("no command should print Error: and exit 1")
endif()
message(STATUS "PASS: no command")

file(REMOVE_RECURSE "${WORK_DIR}")
