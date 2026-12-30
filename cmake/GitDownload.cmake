# Download one tag of a Git repository without history, for packages whose
# repository has too many tags or too large submodules for the download of
# ExternalProject. That one fetches the files of ALL tags and branches with
# GIT_SHALLOW, and submodules with their complete history.
# Used as DOWNLOAD_COMMAND, in addition to GIT_REPOSITORY and GIT_TAG:
#   cmake -DGIT=<git> -DREPOSITORY=<url> -DTAG=<tag> -DDIR=<source dir>
#         [-DSKIP=<submodule>[,<submodule>...]] -P GitDownload.cmake
# SKIP: names of submodules to leave out, also nested ones.
foreach(var GIT REPOSITORY TAG DIR)
  if("${${var}}" STREQUAL "")
    message(FATAL_ERROR "GitDownload.cmake: ${var} is missing")
  endif()
endforeach()

# Run git in DIR, several times if it needs the network
function(run_git tries)
  foreach(try RANGE 1 ${tries})
    execute_process(COMMAND "${GIT}" ${ARGN}
      WORKING_DIRECTORY "${DIR}" RESULT_VARIABLE rc)
    if(rc EQUAL 0)
      return()
    endif()
    message(STATUS "git failed, attempt ${try} of ${tries}")
  endforeach()
  string(JOIN " " command ${ARGN})
  message(FATAL_ERROR "Failed: git ${command}")
endfunction()

file(MAKE_DIRECTORY "${DIR}")
if(NOT EXISTS "${DIR}/.git")
  run_git(1 init --quiet)
endif()
run_git(3 fetch --quiet --depth 1 --no-tags
  "${REPOSITORY}" "+refs/tags/${TAG}:refs/tags/${TAG}")

# Git reports an error, but goes on, if it cannot create single files. On
# Windows this happens with test files whose path is too long. As in
# ExternalProject this is not a failure if the tag is checked out.
execute_process(COMMAND "${GIT}" -c advice.detachedHead=false
  checkout --force "refs/tags/${TAG}"
  WORKING_DIRECTORY "${DIR}" RESULT_VARIABLE rc)
foreach(name IN ITEMS HEAD "refs/tags/${TAG}^{commit}")
  execute_process(COMMAND "${GIT}" rev-parse --verify --quiet "${name}"
    WORKING_DIRECTORY "${DIR}" OUTPUT_VARIABLE commit)
  list(APPEND commits "${commit}")
endforeach()
list(REMOVE_DUPLICATES commits)
list(LENGTH commits count)
if(NOT rc MATCHES "^[01]$" OR NOT count EQUAL 1)
  message(FATAL_ERROR "Failed: git checkout ${TAG}")
endif()

string(REPLACE "," ";" SKIP "${SKIP}")
set(skip_options "")
foreach(name IN LISTS SKIP)
  list(APPEND skip_options -c "submodule.${name}.update=none")
endforeach()
run_git(3 ${skip_options}
  submodule --quiet update --init --recursive --depth 1)
