# ------------------------------------------------------------------------------
# PackageRegistry.cmake - central registration of the packages of the superbuild
#
# Every package file (packages/*.cmake) registers each package it builds once,
# and each of its Help Center cards separately. Help Center, license file and
# project page all read this registry, so the data of a package is maintained
# in one place. A package file that registers nothing stops the configure step.
# How to add a package, step by step: docs/packages.md
#
#   olp_package(<name> VERSION <version>
#               KIND <COMPONENT|DEPENDENCY|BUILD_TOOL>
#               [LICENSE <spdx-expression>] [CATEGORY <category>]
#               [TITLE <title>] [URL <url>] [DESCRIPTION <line>...]
#               [NOTE <text>] [REQUIRE <module>...|NONE])
#
#     <name>    Name of the package. It is the key for all other data of the
#               package and must be unique and stable across releases. Packages
#               with Help Center cards use their display name ("LuaFileSystem"),
#               all others the name of their package file or target ("curl").
#     VERSION   The version that is built, normally ${<PKG>_VER}, which is also
#               the GIT_TAG of the package.
#     KIND      COMPONENT   used directly by the user: Lua modules, programs,
#                           tools. Listed as component.
#               DEPENDENCY  library that is linked or compiled into a component
#                           (also statically or header-only) or a file shipped
#                           with it. Listed as dependency.
#               BUILD_TOOL  only runs during the build, nothing of it is
#                           shipped (swig, winflexbison). Not listed anywhere.
#     LICENSE   License of the code the package brings into the distribution,
#               as SPDX license expression (https://spdx.org/licenses/), e.g.
#               MIT, Apache-2.0, "BSD-3-Clause OR GPL-2.0-only". For a build
#               wrapper (postgres-connector-c) this is the license of the
#               wrapped library, not of the wrapper. Third-party code bundled
#               inside a package is not part of it. Licenses without SPDX
#               identifier are written as LicenseRef-<name>. Required for
#               COMPONENT and DEPENDENCY, not allowed for BUILD_TOOL.
#     CATEGORY  Help Center category. Required for COMPONENT, optional for a
#               DEPENDENCY with Help Center cards (sqlean), not allowed for
#               BUILD_TOOL. Must be one of the categories of the table below,
#               which also gives the emoji of the category.
#     TITLE     Name shown on the project page, if it differs from the package
#               name (e.g. "ZeroBrane Studio"). Not allowed for BUILD_TOOL.
#     URL       Home page of the package, normally the repository it is built
#               from, without ".git". Must start with https://. Required for
#               COMPONENT and DEPENDENCY, not allowed for BUILD_TOOL.
#     DESCRIPTION
#               What the package is for, in a few words, for the tables of the
#               project page. Markdown is allowed, "|" is not. One argument per
#               line of the table cell, normally only one, each at most
#               OLP_DESCRIPTION_MAX characters, so that all tables fit the page.
#               Required for COMPONENT and DEPENDENCY, not allowed for
#               BUILD_TOOL.
#     NOTE      Optional paragraph in Markdown, shown on the project page below
#               the table with the package, for details that are too long for
#               DESCRIPTION. Only allowed for COMPONENT.
#     REQUIRE   Names for require(), the main module first, or NONE for programs
#               and extensions. Submodules are only named if a user needs them
#               often. Names that depend on the use are written like
#               "luasql.<driver>". Listed in AGENTS.md (cmake/AgentsFile.cmake).
#               Required for COMPONENT, not allowed for other packages.
#
#   olp_license_files(<package> <pattern>...)
#
#     Names the files with the original license texts of a package, which are
#     shipped unchanged below share/licenses/<package>. Not needed for most
#     packages: without it, all files in the top folder of the source tree are
#     taken whose name starts with LICENSE, LICENCE, UNLICENSE, COPYING,
#     COPYRIGHT, NOTICE or THIRD-PARTY (any case). The call replaces this
#     default. It is needed if the texts are elsewhere, if third-party code
#     inside the package has its own license files, or if a text in the top
#     folder does not apply (COPYING of zstd). Wildcards are those of
#     file(GLOB), each pattern must match a file:
#       docs/licence.txt    relative to the source tree
#       <BINARY_DIR>/...    in the build tree of the package, for sources it
#                           downloads while it is configured (FetchContent
#                           puts them into _deps/<name>-src)
#       absolute path       text kept in packages/licenses, for code that comes
#                           without a license file
#     The package must be registered before and must not be a BUILD_TOOL.
#
#   olp_doc(<package> PATH <path> LABEL <label> [NAME <name>])
#
#     Adds a card to the Help Center. Version and category come from the
#     package, which must be registered before with olp_package() and have
#     a CATEGORY.
#     PATH      Document, relative to share/doc of the distribution.
#     LABEL     Title of the card.
#     NAME      Name shown on the card, if it differs from the package name
#               (e.g. "re" for a second card of LPeg).
#
#   olp_license_manifest(<file>)
#
#     Writes the license data of all shipped packages to <file>, the input of
#     cmake/CollectLicenses.cmake, which copies the license texts at the end of
#     the build. <file> only changes if the data changes.
#
#   olp_license_page(<file> <license>)
#
#     Writes the text of the installer's license page to <file>: the file
#     <license> with the license of OneLuaPro itself, followed by a table of all
#     shipped packages with their licenses. Must be called after all packages
#     are registered. Lines have at most 80 characters, both installers show
#     them in a font with fixed width.
#
#   olp_package_summary()
#
#     Prints the number of registered packages per kind.
#
#   olp_help_center_cards(<var>)
#
#     Stores the HTML of all cards, grouped by category, in <var>. Categories
#     are sorted alphabetically, cards by label (case-insensitive); the card
#     "Lua Core Reference" comes first in its category.
#
# Example:
#   olp_package(wxLua VERSION ${WXLUA_VER}
#     KIND COMPONENT LICENSE "LGPL-2.0-or-later WITH WxWindows-exception-3.1"
#     CATEGORY "GUI Development"
#     URL https://github.com/OneLuaPro/wxlua
#     REQUIRE wx
#     DESCRIPTION "Native Windows GUIs with wxWidgets")
#   olp_doc(wxLua PATH wxLua/wxlua.html    LABEL "wxLua User Manual")
#   olp_doc(wxLua PATH wxLua/wxluaref.html LABEL "wxLua API Reference")
#   olp_package(curl VERSION ${CURL_VER}
#     KIND DEPENDENCY LICENSE curl
#     URL https://github.com/curl/curl
#     DESCRIPTION "URL transfer library")
#   olp_license_files(curl COPYING LICENSES/*)
#
# Errors (FATAL_ERROR): a package registered twice, a missing VERSION, a missing
# or unknown KIND, a missing or malformed LICENSE, a missing or unknown
# category, a missing or malformed URL, a missing or too long DESCRIPTION, a card
# of an unregistered package or of a package without category, a NOTE of a
# package that is not a COMPONENT, a COMPONENT without REQUIRE or REQUIRE of any
# other package, a malformed module name, license files of an unregistered package or a
# build tool or named twice, an absolute path of a license file that does not
# exist, a shipped package without target.
#
# With BUILD_ONLY only the selected package files are included, so only the
# selected packages are registered.
# ------------------------------------------------------------------------------
cmake_policy(VERSION 3.15)

# Maximum length of a line of DESCRIPTION
set_property(GLOBAL PROPERTY OLP_DESCRIPTION_MAX 38)

# Help Center categories and their emoji, as pairs "<category>" "<emoji>"
set_property(GLOBAL PROPERTY OLP_CATEGORY_TABLE
  "Core & Language"                     "💎"
  "Data Processing & Formats"           "📊"
  "Database Interfaces"                 "🗄️"
  "Development Tools"                   "🛠️"
  "GUI Development"                     "🖥️"
  "Hardware & System Interfaces"        "🔌"
  "Maintenance & System"                "🛡️"
  "Networking & Security"               "🌐"
  "Process Communication & Automation"  "🤖"
  "Software Engineering & Testing"      "🧪"
)

# Returns the emoji of <category> in <var>, empty if the category is unknown
function(_olp_category_emoji category var)
  set(emoji "")
  get_property(table GLOBAL PROPERTY OLP_CATEGORY_TABLE)
  list(FIND table "${category}" idx)
  if(idx GREATER -1)
    math(EXPR is_name "${idx} % 2")
    if(is_name EQUAL 0)
      math(EXPR idx "${idx} + 1")
      list(GET table ${idx} emoji)
    endif()
  endif()
  set(${var} "${emoji}" PARENT_SCOPE)
endfunction()

# ------------------------------------------------------------------------------
function(olp_package name)
  cmake_parse_arguments(ARG "" "VERSION;KIND;LICENSE;CATEGORY;TITLE;URL;NOTE" "DESCRIPTION;REQUIRE" ${ARGN})
  if(ARG_UNPARSED_ARGUMENTS)
    message(FATAL_ERROR "olp_package(${name}): unknown arguments: ${ARG_UNPARSED_ARGUMENTS}")
  endif()
  get_property(packages GLOBAL PROPERTY OLP_PACKAGES)
  if(name IN_LIST packages)
    message(FATAL_ERROR "olp_package(${name}): package is registered twice")
  endif()
  if("${ARG_VERSION}" STREQUAL "")
    message(FATAL_ERROR "olp_package(${name}): VERSION is missing or empty")
  endif()
  if(NOT "${ARG_KIND}" MATCHES "^(COMPONENT|DEPENDENCY|BUILD_TOOL)$")
    message(FATAL_ERROR "olp_package(${name}): KIND must be COMPONENT, DEPENDENCY "
            "or BUILD_TOOL, got '${ARG_KIND}'")
  endif()
  if(ARG_KIND STREQUAL "BUILD_TOOL")
    if(NOT "${ARG_LICENSE}" STREQUAL "")
      message(FATAL_ERROR "olp_package(${name}): a BUILD_TOOL is not shipped, "
              "remove LICENSE")
    endif()
  elseif("${ARG_LICENSE}" STREQUAL "")
    message(FATAL_ERROR "olp_package(${name}): LICENSE is missing, every shipped "
            "package needs its SPDX license expression")
  else()
    # SPDX license expression: identifiers joined by AND, OR, WITH, with
    # optional parentheses, e.g. "(MIT OR Apache-2.0) AND BSD-3-Clause"
    set(id "[A-Za-z0-9][A-Za-z0-9.+-]*")
    set(term "[(]*${id}[)]*")
    if(NOT "${ARG_LICENSE}" MATCHES "^${term}( (AND|OR|WITH) ${term})*$")
      message(FATAL_ERROR "olp_package(${name}): LICENSE '${ARG_LICENSE}' is not "
              "an SPDX license expression")
    endif()
  endif()
  if(ARG_KIND STREQUAL "BUILD_TOOL")
    if(NOT "${ARG_CATEGORY}" STREQUAL "")
      message(FATAL_ERROR "olp_package(${name}): a BUILD_TOOL has no CATEGORY")
    endif()
  elseif(ARG_KIND STREQUAL "COMPONENT" OR NOT "${ARG_CATEGORY}" STREQUAL "")
    _olp_category_emoji("${ARG_CATEGORY}" emoji)
    if("${emoji}" STREQUAL "")
      message(FATAL_ERROR "olp_package(${name}): missing or unknown CATEGORY "
              "'${ARG_CATEGORY}', add it to the table in cmake/PackageRegistry.cmake")
    endif()
  endif()
  if(ARG_KIND STREQUAL "BUILD_TOOL")
    if(NOT "${ARG_TITLE}${ARG_URL}${ARG_DESCRIPTION}" STREQUAL "")
      message(FATAL_ERROR "olp_package(${name}): a BUILD_TOOL is not listed, "
              "remove TITLE, URL and DESCRIPTION")
    endif()
  else()
    if(NOT "${ARG_URL}" MATCHES "^https://[^ |]+$" OR "${ARG_URL}" MATCHES "[.]git$")
      message(FATAL_ERROR "olp_package(${name}): URL must be an https:// address "
              "without .git at the end, got '${ARG_URL}'")
    endif()
    if("${ARG_DESCRIPTION}" STREQUAL "")
      message(FATAL_ERROR "olp_package(${name}): DESCRIPTION is missing")
    endif()
    if("${ARG_TITLE}${ARG_DESCRIPTION}" MATCHES "[|]")
      message(FATAL_ERROR "olp_package(${name}): '|' is not allowed in TITLE and "
              "DESCRIPTION, it separates table columns")
    endif()
    get_property(max GLOBAL PROPERTY OLP_DESCRIPTION_MAX)
    foreach(line IN LISTS ARG_DESCRIPTION)
      string(LENGTH "${line}" length)
      if(length GREATER max)
        message(FATAL_ERROR "olp_package(${name}): DESCRIPTION line '${line}' has "
                "${length} characters, at most ${max} are allowed")
      endif()
    endforeach()
  endif()
  if(NOT "${ARG_NOTE}" STREQUAL "" AND NOT ARG_KIND STREQUAL "COMPONENT")
    message(FATAL_ERROR "olp_package(${name}): NOTE is only allowed for a COMPONENT")
  endif()
  if(ARG_KIND STREQUAL "COMPONENT")
    if("${ARG_REQUIRE}" STREQUAL "")
      message(FATAL_ERROR "olp_package(${name}): REQUIRE is missing, give the "
              "names for require() or NONE")
    elseif("${ARG_REQUIRE}" STREQUAL "NONE")
      set(ARG_REQUIRE "")
    endif()
    foreach(module IN LISTS ARG_REQUIRE)
      if(NOT "${module}" MATCHES "^[A-Za-z0-9_.<>-]+$" OR module STREQUAL "NONE")
        message(FATAL_ERROR "olp_package(${name}): '${module}' in REQUIRE is not "
                "a module name")
      endif()
    endforeach()
  elseif(NOT "${ARG_REQUIRE}" STREQUAL "")
    message(FATAL_ERROR "olp_package(${name}): REQUIRE is only allowed for a "
            "COMPONENT")
  endif()
  if("${ARG_TITLE}" STREQUAL "")
    set(ARG_TITLE "${name}")
  endif()
  # Target of the package: its name or, if the package has a display name, the
  # name of the package file (LuaFileSystem is built by luafilesystem)
  set(target "${name}")
  if(NOT TARGET "${target}")
    get_filename_component(target "${CMAKE_CURRENT_LIST_FILE}" NAME_WE)
  endif()
  set_property(GLOBAL APPEND PROPERTY OLP_PACKAGES "${name}")
  set_property(GLOBAL PROPERTY OLP_PKG_${name}_VERSION "${ARG_VERSION}")
  set_property(GLOBAL PROPERTY OLP_PKG_${name}_KIND "${ARG_KIND}")
  set_property(GLOBAL PROPERTY OLP_PKG_${name}_LICENSE "${ARG_LICENSE}")
  set_property(GLOBAL PROPERTY OLP_PKG_${name}_TARGET "${target}")
  set_property(GLOBAL PROPERTY OLP_PKG_${name}_CATEGORY "${ARG_CATEGORY}")
  set_property(GLOBAL PROPERTY OLP_PKG_${name}_TITLE "${ARG_TITLE}")
  set_property(GLOBAL PROPERTY OLP_PKG_${name}_URL "${ARG_URL}")
  set_property(GLOBAL PROPERTY OLP_PKG_${name}_DESCRIPTION "${ARG_DESCRIPTION}")
  set_property(GLOBAL PROPERTY OLP_PKG_${name}_NOTE "${ARG_NOTE}")
  set_property(GLOBAL PROPERTY OLP_PKG_${name}_REQUIRE "${ARG_REQUIRE}")
endfunction()

# ------------------------------------------------------------------------------
function(olp_license_files package)
  get_property(packages GLOBAL PROPERTY OLP_PACKAGES)
  if(NOT package IN_LIST packages)
    message(FATAL_ERROR "olp_license_files(${package}): package is not "
            "registered, call olp_package(${package} ...) first")
  endif()
  get_property(kind GLOBAL PROPERTY OLP_PKG_${package}_KIND)
  if(kind STREQUAL "BUILD_TOOL")
    message(FATAL_ERROR "olp_license_files(${package}): a BUILD_TOOL is not shipped")
  endif()
  get_property(files GLOBAL PROPERTY OLP_PKG_${package}_LICENSE_FILES)
  if(NOT "${files}" STREQUAL "")
    message(FATAL_ERROR "olp_license_files(${package}): called twice")
  endif()
  if("${ARGN}" STREQUAL "")
    message(FATAL_ERROR "olp_license_files(${package}): no files given")
  endif()
  foreach(pattern IN LISTS ARGN)
    if(IS_ABSOLUTE "${pattern}" AND NOT EXISTS "${pattern}")
      message(FATAL_ERROR "olp_license_files(${package}): ${pattern} does not exist")
    endif()
  endforeach()
  set_property(GLOBAL PROPERTY OLP_PKG_${package}_LICENSE_FILES "${ARGN}")
endfunction()

# ------------------------------------------------------------------------------
function(olp_doc package)
  cmake_parse_arguments(ARG "" "PATH;LABEL;NAME" "" ${ARGN})
  if(ARG_UNPARSED_ARGUMENTS)
    message(FATAL_ERROR "olp_doc(${package}): unknown arguments: ${ARG_UNPARSED_ARGUMENTS}")
  endif()
  get_property(packages GLOBAL PROPERTY OLP_PACKAGES)
  if(NOT package IN_LIST packages)
    message(FATAL_ERROR "olp_doc(${package}): package is not registered, "
            "call olp_package(${package} ...) first")
  endif()
  if("${ARG_PATH}" STREQUAL "" OR "${ARG_LABEL}" STREQUAL "")
    message(FATAL_ERROR "olp_doc(${package}): PATH and LABEL are required")
  endif()
  get_property(category GLOBAL PROPERTY OLP_PKG_${package}_CATEGORY)
  if("${category}" STREQUAL "")
    message(FATAL_ERROR "olp_doc(${package}): the package has no CATEGORY, "
            "add one to olp_package(${package} ...)")
  endif()
  if(NOT DEFINED ARG_NAME)
    set(ARG_NAME "${package}")
  endif()
  get_property(count GLOBAL PROPERTY OLP_DOC_COUNT)
  if(NOT count)
    set(count 0)
  endif()
  set_property(GLOBAL PROPERTY OLP_DOC_${count}_PACKAGE "${package}")
  set_property(GLOBAL PROPERTY OLP_DOC_${count}_NAME "${ARG_NAME}")
  set_property(GLOBAL PROPERTY OLP_DOC_${count}_PATH "${ARG_PATH}")
  set_property(GLOBAL PROPERTY OLP_DOC_${count}_LABEL "${ARG_LABEL}")
  math(EXPR count "${count} + 1")
  set_property(GLOBAL PROPERTY OLP_DOC_COUNT ${count})
endfunction()

# ------------------------------------------------------------------------------
# Stores all packages except build tools in <var>, sorted by the displayed name
function(_olp_shipped_packages var)
  set(shipped "")
  get_property(packages GLOBAL PROPERTY OLP_PACKAGES)
  foreach(pkg IN LISTS packages)
    get_property(kind GLOBAL PROPERTY OLP_PKG_${pkg}_KIND)
    if(NOT kind STREQUAL "BUILD_TOOL")
      get_property(title GLOBAL PROPERTY OLP_PKG_${pkg}_TITLE)
      # A tab sorts before all other characters: "Lua" comes before "luacheck"
      list(APPEND shipped "${title}\t${pkg}")
    endif()
  endforeach()
  list(SORT shipped COMPARE STRING CASE INSENSITIVE)
  list(TRANSFORM shipped REPLACE "^.*\t" "")
  set(${var} "${shipped}" PARENT_SCOPE)
endfunction()

# ------------------------------------------------------------------------------
# Stores the number of Lua libraries in <var>, rounded down to a multiple of ten
# for the text "more than ...": all components with a Help Center card except
# Lua itself, which leaves out ZeroBrane Studio and the extensions for VS Code
function(_olp_library_count var)
  set(libraries "")
  get_property(count GLOBAL PROPERTY OLP_DOC_COUNT)
  math(EXPR last "${count} - 1")
  foreach(i RANGE 0 ${last})
    get_property(pkg GLOBAL PROPERTY OLP_DOC_${i}_PACKAGE)
    get_property(kind GLOBAL PROPERTY OLP_PKG_${pkg}_KIND)
    if(kind STREQUAL "COMPONENT" AND NOT pkg STREQUAL "Lua")
      list(APPEND libraries "${pkg}")
    endif()
  endforeach()
  list(REMOVE_DUPLICATES libraries)
  list(LENGTH libraries count)
  math(EXPR count "(${count} - 1) / 10 * 10")
  set(${var} "${count}" PARENT_SCOPE)
endfunction()

# ------------------------------------------------------------------------------
function(olp_license_manifest file)
  set(content "")
  _olp_shipped_packages(shipped)
  foreach(pkg IN LISTS shipped)
    get_property(target GLOBAL PROPERTY OLP_PKG_${pkg}_TARGET)
    if(NOT TARGET "${target}")
      message(FATAL_ERROR "olp_license_manifest(): package ${pkg} has no target, "
              "neither '${pkg}' nor '${target}' (its package file) exists")
    endif()
    foreach(field TITLE VERSION LICENSE URL LICENSE_FILES)
      get_property(value GLOBAL PROPERTY OLP_PKG_${pkg}_${field})
      string(APPEND content "set(${pkg}_${field} [==[${value}]==])\n")
    endforeach()
    ExternalProject_Get_Property(${target} SOURCE_DIR BINARY_DIR)
    string(APPEND content "set(${pkg}_SOURCE_DIR [==[${SOURCE_DIR}]==])\n"
                          "set(${pkg}_BINARY_DIR [==[${BINARY_DIR}]==])\n")
  endforeach()
  # file(GENERATE) keeps the time stamp of an unchanged file
  file(GENERATE OUTPUT "${file}" CONTENT
    "# Generated by olp_license_manifest(), read by cmake/CollectLicenses.cmake
set(PACKAGES [==[${shipped}]==])
${content}")
endfunction()

# ------------------------------------------------------------------------------
function(olp_license_page file license)
  if(NOT EXISTS "${license}")
    message(FATAL_ERROR "olp_license_page(): ${license} does not exist")
  endif()
  set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${license}")
  file(READ "${license}" own)
  string(REPLACE "\r\n" "\n" own "${own}")
  string(REGEX REPLACE "\n+$" "" own "${own}")

  # Table with two columns, the first as wide as the longest name
  _olp_shipped_packages(shipped)
  set(width 0)
  foreach(pkg IN LISTS shipped)
    get_property(title GLOBAL PROPERTY OLP_PKG_${pkg}_TITLE)
    string(LENGTH "${title}" length)
    if(length GREATER width)
      set(width ${length})
    endif()
  endforeach()
  set(table "")
  foreach(pkg IN LISTS shipped)
    get_property(title GLOBAL PROPERTY OLP_PKG_${pkg}_TITLE)
    get_property(spdx GLOBAL PROPERTY OLP_PKG_${pkg}_LICENSE)
    string(LENGTH "${title}" length)
    math(EXPR gap "${width} - ${length} + 2")
    string(REPEAT " " ${gap} gap)
    string(APPEND table "${title}${gap}${spdx}\n")
  endforeach()

  string(REPEAT "-" 80 line)
  # file(CONFIGURE) keeps the time stamp of an unchanged file
  file(CONFIGURE OUTPUT "${file}" @ONLY NEWLINE_STYLE WIN32 CONTENT
    "${own}

${line}

The license above applies to OneLuaPro itself. The distribution also contains
the packages listed below, each under its own license.

After the installation you find the original license texts of all packages in
the file THIRD-PARTY-NOTICES.txt and in the folder share\\licenses.

The second column holds SPDX license expressions, see https://spdx.org/licenses.

${table}")
endfunction()

# ------------------------------------------------------------------------------
function(olp_package_summary)
  get_property(packages GLOBAL PROPERTY OLP_PACKAGES)
  set(n_COMPONENT 0)
  set(n_DEPENDENCY 0)
  set(n_BUILD_TOOL 0)
  foreach(pkg IN LISTS packages)
    get_property(kind GLOBAL PROPERTY OLP_PKG_${pkg}_KIND)
    math(EXPR n_${kind} "${n_${kind}} + 1")
  endforeach()
  list(LENGTH packages total)
  message(STATUS "Registered packages: ${total} (${n_COMPONENT} components, "
          "${n_DEPENDENCY} dependencies, ${n_BUILD_TOOL} build tools)")
endfunction()

# ------------------------------------------------------------------------------
function(olp_help_center_cards var)
  set(html "")
  get_property(count GLOBAL PROPERTY OLP_DOC_COUNT)
  if(NOT count)
    set(${var} "" PARENT_SCOPE)
    return()
  endif()
  math(EXPR last "${count} - 1")

  # 1. Collect all categories
  set(categories "")
  foreach(i RANGE 0 ${last})
    get_property(pkg GLOBAL PROPERTY OLP_DOC_${i}_PACKAGE)
    get_property(cat GLOBAL PROPERTY OLP_PKG_${pkg}_CATEGORY)
    set(_cat_${i} "${cat}")
    list(APPEND categories "${cat}")
  endforeach()
  list(REMOVE_DUPLICATES categories)
  list(SORT categories)

  # 2. Generate HTML per category
  foreach(current IN LISTS categories)
    string(APPEND html "<h2 class='category-title'>${current}</h2>\n<div class='grid'>\n")

    # Sort the cards of the category by label, ignoring case. '###' separates
    # the label from the card index and avoids CMake list splitting.
    set(entries "")
    foreach(i RANGE 0 ${last})
      if(_cat_${i} STREQUAL current)
        get_property(label GLOBAL PROPERTY OLP_DOC_${i}_LABEL)
        list(APPEND entries "${label}###${i}")
      endif()
    endforeach()
    list(SORT entries CASE INSENSITIVE)

    # Move the "Lua Core Reference" card to the top
    set(lua_entry "")
    foreach(entry IN LISTS entries)
      if(entry MATCHES "^Lua Core Reference###")
        set(lua_entry "${entry}")
        break()
      endif()
    endforeach()
    if(lua_entry)
      list(REMOVE_ITEM entries "${lua_entry}")
      list(INSERT entries 0 "${lua_entry}")
    endif()

    foreach(entry IN LISTS entries)
      string(REGEX REPLACE ".*###" "" i "${entry}")
      get_property(pkg   GLOBAL PROPERTY OLP_DOC_${i}_PACKAGE)
      get_property(name  GLOBAL PROPERTY OLP_DOC_${i}_NAME)
      get_property(path  GLOBAL PROPERTY OLP_DOC_${i}_PATH)
      get_property(label GLOBAL PROPERTY OLP_DOC_${i}_LABEL)
      get_property(version GLOBAL PROPERTY OLP_PKG_${pkg}_VERSION)
      _olp_category_emoji("${current}" icon)

      string(APPEND html
        "<div class='card'>\n"
        "  <a href='${path}' class='card-link' target='_blank' rel='noopener noreferrer'>\n"
        "    <span class='icon'>${icon}</span>\n"
        "    <div class='info'>\n"
        "      <strong>${label}</strong>\n"
        "      <small>${name} <span class='version-tag'>${version}</span></small>\n"
        "    </div>\n"
        "  </a>\n"
        "  <button class='copy-btn' onclick=\"copyToClipboard(event, '${path}')\" title='Copy folder path to clipboard'>\n"
        "    <span class='btn-icon'>📁</span>\n"
        "  </button>\n"
        "</div>\n")
    endforeach()

    string(APPEND html "</div>\n")
  endforeach()
  set(${var} "${html}" PARENT_SCOPE)
endfunction()
