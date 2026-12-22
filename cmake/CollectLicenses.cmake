# ------------------------------------------------------------------------------
# CollectLicenses.cmake - license texts of the distribution
#
# Copies the original license texts of all shipped packages out of their source
# trees and joins them in one file:
#
#   <TARGET_DIR>/share/licenses/<package>/...  unchanged copies
#   <TARGET_DIR>/THIRD-PARTY-NOTICES.txt       overview and all texts
#
# Runs as a step of finalize_install, because the source trees only exist after
# the build, and before the checksums are generated. Both outputs are always
# created from scratch. In a partial build (BUILD_ONLY) they contain the
# packages of this build.
#
# Usage:
#   cmake -DMANIFEST=<file> -DTARGET_DIR=<dir> -P CollectLicenses.cmake
#
#   MANIFEST    written by olp_license_manifest(), see PackageRegistry.cmake,
#               which also describes which files are taken (olp_license_files)
#   TARGET_DIR  root folder of the distribution
#
# A package without any license file and a pattern of olp_license_files() that
# matches nothing are errors: upstream has moved or renamed its license. All of
# them are reported at once, nothing is written then.
#
# In THIRD-PARTY-NOTICES.txt a text that occurs several times (many copies of
# the Apache License) is printed once, the others refer to it. Line ends are
# unified there, a byte order mark is removed, and a copyright sign in Latin-1
# is converted, so that the file is UTF-8.
# ------------------------------------------------------------------------------
cmake_minimum_required(VERSION 3.21)

foreach(var MANIFEST TARGET_DIR)
  if("${${var}}" STREQUAL "")
    message(FATAL_ERROR "CollectLicenses.cmake: -D${var}=... is missing")
  endif()
endforeach()
include("${MANIFEST}")

# License files in the top folder of a source tree (compared in lower case)
set(DEFAULT_REGEX "^((un)?licen[cs]e|copying|copyright|notice|third-?party)")

# ------------------------------------------------------------------------------
# 1. Find the files. FILES_<pkg> lists "<file>|<path in share/licenses/<pkg>>"
set(errors "")
foreach(pkg IN LISTS PACKAGES)
  set(FILES_${pkg} "")
  set(src "${${pkg}_SOURCE_DIR}")
  set(bin "${${pkg}_BINARY_DIR}")
  if("${${pkg}_LICENSE_FILES}" STREQUAL "")
    file(GLOB names RELATIVE "${src}" "${src}/*")
    foreach(name IN LISTS names)
      string(TOLOWER "${name}" lower)
      if(lower MATCHES "${DEFAULT_REGEX}" AND NOT IS_DIRECTORY "${src}/${name}")
        list(APPEND FILES_${pkg} "${src}/${name}|${name}")
      endif()
    endforeach()
    if("${FILES_${pkg}}" STREQUAL "")
      string(APPEND errors "\n  ${pkg}: no license file in ${src}")
    endif()
  else()
    foreach(pattern IN LISTS ${pkg}_LICENSE_FILES)
      if(IS_ABSOLUTE "${pattern}")
        get_filename_component(base "${pattern}" DIRECTORY)
        get_filename_component(pattern "${pattern}" NAME)
      elseif(pattern MATCHES "^<BINARY_DIR>/(.+)$")
        set(base "${bin}")
        set(pattern "${CMAKE_MATCH_1}")
      else()
        set(base "${src}")
      endif()
      file(GLOB names RELATIVE "${base}" "${base}/${pattern}")
      set(found FALSE)
      foreach(name IN LISTS names)
        if(NOT IS_DIRECTORY "${base}/${name}")
          set(found TRUE)
          # "_deps/" is only the download folder of FetchContent
          string(REGEX REPLACE "^_deps/" "" path "${name}")
          list(APPEND FILES_${pkg} "${base}/${name}|${path}")
        endif()
      endforeach()
      if(NOT found)
        string(APPEND errors "\n  ${pkg}: ${pattern} not found in ${base}")
      endif()
    endforeach()
    list(REMOVE_DUPLICATES FILES_${pkg})
  endif()
endforeach()
if(NOT "${errors}" STREQUAL "")
  message(FATAL_ERROR "License files are missing:${errors}\n"
          "Check the source tree and adjust olp_license_files() in the "
          "package file, see cmake/PackageRegistry.cmake.")
endif()

# ------------------------------------------------------------------------------
# 2. Copy the files and compose the notices file
string(REPEAT "=" 80 line_package)
string(REPEAT "-" 80 line_file)
string(REPEAT " " 40 spaces)
string(ASCII 239 187 191 bom)
string(ASCII 32 169 copyright_latin1)
string(ASCII 32 194 169 copyright_utf8)

# Pads <text> with blanks to <width> characters and appends it to <var>
function(append_column var text width)
  string(LENGTH "${text}" length)
  math(EXPR missing "${width} - ${length}")
  if(missing LESS 1)
    set(missing 1)
  endif()
  string(SUBSTRING "${spaces}" 0 ${missing} fill)
  set(${var} "${${var}}${text}${fill}" PARENT_SCOPE)
endfunction()

file(REMOVE_RECURSE "${TARGET_DIR}/share/licenses")
set(overview "")
set(texts "")
set(n_files 0)
foreach(pkg IN LISTS PACKAGES)
  set(row "")
  append_column(row "${${pkg}_TITLE}" 34)
  append_column(row "${${pkg}_VERSION}" 38)
  string(APPEND overview "${row}${${pkg}_LICENSE}\n")

  string(APPEND texts "\n${line_package}\n${${pkg}_TITLE}\n\n"
    "Version:  ${${pkg}_VERSION}\n"
    "License:  ${${pkg}_LICENSE}\n"
    "Source:   ${${pkg}_URL}\n"
    "Files:    share/licenses/${pkg}\n"
    "${line_package}\n")

  foreach(entry IN LISTS FILES_${pkg})
    string(REGEX MATCH "^(.*)[|](.*)$" _ "${entry}")
    set(file "${CMAKE_MATCH_1}")
    set(path "${CMAKE_MATCH_2}")
    set(copy "${TARGET_DIR}/share/licenses/${pkg}/${path}")
    get_filename_component(dir "${copy}" DIRECTORY)
    file(MAKE_DIRECTORY "${dir}")
    file(COPY_FILE "${file}" "${copy}")
    math(EXPR n_files "${n_files} + 1")

    file(READ "${file}" text)
    string(REPLACE "${bom}" "" text "${text}")
    string(REPLACE "${copyright_latin1}" "${copyright_utf8}" text "${text}")
    string(REPLACE "\r\n" "\n" text "${text}")
    string(REPLACE "\r" "\n" text "${text}")
    string(REGEX REPLACE "\n+$" "" text "${text}")
    string(APPEND texts "\n[${path}]\n\n")
    string(SHA256 hash "${text}")
    if(DEFINED SEEN_${hash})
      string(APPEND texts "Same text as ${SEEN_${hash}} above.\n")
    else()
      set(SEEN_${hash} "[${path}] of ${${pkg}_TITLE}")
      string(APPEND texts "${text}\n")
    endif()
    string(APPEND texts "\n${line_file}\n")
  endforeach()
endforeach()

file(WRITE "${TARGET_DIR}/THIRD-PARTY-NOTICES.txt"
"THIRD-PARTY NOTICES
${line_package}

The OneLuaPro distribution contains the packages listed below, as separate
files or compiled into them. Each package is under its own license. This file
holds the original license texts of all packages, including those of third-party
code inside a package. The same texts are in the folder share/licenses.

Where a license requires that a library can be replaced by a modified version
(LGPL), the sources and build scripts at https://github.com/OneLuaPro allow
rebuilding and relinking the modules concerned.

The last column holds SPDX license expressions, see https://spdx.org/licenses.

${overview}${texts}")

list(LENGTH PACKAGES n_packages)
message(STATUS "Collected ${n_files} license files of ${n_packages} packages")
