# ------------------------------------------------------------------------------
# ProjectPage.cmake - generates the project page https://github.com/OneLuaPro
#
#   olp_project_page(<target> TEMPLATE_DIR <dir> OUTPUT_DIR <dir>
#                    [PUBLISH_DIR <dir>])
#
#     Fills the template <TEMPLATE_DIR>/README.md.in with the data of all
#     registered packages (cmake/PackageRegistry.cmake) and writes the result to
#     <OUTPUT_DIR>/README.md. Call it after all packages are registered and all
#     their add_dependencies() are done.
#
#     <target>     Completes the page: it copies the folder <TEMPLATE_DIR>/assets
#                  to <OUTPUT_DIR> and, if PUBLISH_DIR is set, the whole page to
#                  PUBLISH_DIR. It warns about packages that are built from a
#                  branch instead of a tag. It is not part of the normal build
#                  and builds no package.
#     PUBLISH_DIR  Folder "profile" in a clone of the repository
#                  https://github.com/OneLuaPro/.github.
#
#     With BUILD_ONLY not all packages are registered. Then no page is written
#     and the target only prints an error.
#
# Placeholders of the template:
#   @OLP_LIBRARY_COUNT@  Number of Lua libraries, rounded down to a multiple of
#                        ten, for the text "more than ...".
#   @OLP_COMPONENTS@     One heading and one table per category with all packages
#                        of KIND COMPONENT, followed by their NOTEs.
#   @OLP_DEPENDENCIES@   Table of all packages of KIND DEPENDENCY. "Used by"
#                        lists the components that need the package, directly or
#                        through other dependencies, found with
#                        add_dependencies().
#   @OLP_LICENSES@       List of all packages that are not under the MIT license.
#
# Versions are shown in a uniform style: curl-8_21_0 becomes v8.21.0. A commit id
# is shortened to 7 characters, a date stays as it is.
#
# GitHub makes a table as wide as its content. To make all tables equally wide,
# the header cells are filled up with non-breaking spaces until they are wider
# than every entry of their column.
# ------------------------------------------------------------------------------
cmake_policy(VERSION 3.15)

# Longest line in the column "Used by", longer lists are wrapped
set_property(GLOBAL PROPERTY OLP_USED_BY_MAX 40)

# ------------------------------------------------------------------------------
# Is <version> a branch, i.e. not a fixed state of the sources?
function(_olp_is_branch version var)
  if("${version}" MATCHES "^origin/" OR NOT "${version}" MATCHES "[0-9]")
    set(${var} TRUE PARENT_SCOPE)
  else()
    set(${var} FALSE PARENT_SCOPE)
  endif()
endfunction()

# Stores <version> in a uniform style in <var>
function(_olp_display_version version var)
  _olp_is_branch("${version}" is_branch)
  string(LENGTH "${version}" length)
  if(length EQUAL 40 AND "${version}" MATCHES "^[0-9a-f]+$")
    string(SUBSTRING "${version}" 0 7 version)
  elseif(NOT is_branch AND
         NOT "${version}" MATCHES "^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$")
    # <prefix><number><rest>, where the number may contain "_" instead of "."
    string(REGEX MATCH "^[^0-9]*([0-9][0-9._]*)(.*)$" matched "${version}")
    set(rest "${CMAKE_MATCH_2}")
    string(REPLACE "_" "." number "${CMAKE_MATCH_1}")
    set(version "v${number}${rest}")
  endif()
  set(${var} "${version}" PARENT_SCOPE)
endfunction()

# ------------------------------------------------------------------------------
# Estimates the width of <text> in 1/100 em of a typical sans-serif font and
# raises <var> to it, if it is larger. <br> starts a new line. CODE: monospace
# font with a frame, as used by GitHub for `text`.
function(_olp_max_text_width var text)
  set(max "${${var}}")
  string(REPLACE "<br>" ";" lines "${text}")
  foreach(line IN LISTS lines)
    string(LENGTH "${line}" all)
    if("CODE" IN_LIST ARGN)
      math(EXPR width "${all} * 52 + 70")
    else()
      string(REGEX REPLACE "[^A-Zmw0-9%&@+]" "" wide "${line}")
      string(REGEX REPLACE "[^][ijltfrI .,:;!|'()/`-]" "" narrow "${line}")
      string(LENGTH "${wide}" wide)
      string(LENGTH "${narrow}" narrow)
      math(EXPR width "${all} * 55 + ${wide} * 12 - ${narrow} * 22")
    endif()
    if(width GREATER max)
      set(max ${width})
    endif()
  endforeach()
  set(${var} ${max} PARENT_SCOPE)
endfunction()

# Stores <text> in <var>, filled up with non-breaking spaces to <width>
function(_olp_pad_header text width var)
  set(own 0)
  _olp_max_text_width(own "${text}")
  # One space is about 27/100 em wide; round up
  math(EXPR count "(${width} - ${own} + 26) / 27")
  if(count GREATER 0)
    string(REPEAT "&nbsp;" ${count} spaces)
    string(APPEND text "${spaces}")
  endif()
  set(${var} "${text}" PARENT_SCOPE)
endfunction()

# ------------------------------------------------------------------------------
# Adds the names of all components that need the dependency packages below
# <target> to the properties OLP_PAGE_USERS_<package>
function(_olp_collect_users target component)
  set(pending "${target}")
  set(seen "${target}")
  while(pending)
    list(GET pending 0 current)
    list(REMOVE_AT pending 0)
    get_target_property(needed "${current}" MANUALLY_ADDED_DEPENDENCIES)
    if(NOT needed)
      continue()
    endif()
    foreach(dep IN LISTS needed)
      if("${dep}" IN_LIST seen OR NOT TARGET "${dep}")
        continue()
      endif()
      list(APPEND seen "${dep}")
      get_property(pkg GLOBAL PROPERTY OLP_PAGE_PACKAGE_OF_${dep})
      if(NOT "${pkg}" STREQUAL "")
        get_property(kind GLOBAL PROPERTY OLP_PKG_${pkg}_KIND)
        if(NOT kind STREQUAL "DEPENDENCY")
          continue()
        endif()
        set_property(GLOBAL APPEND PROPERTY OLP_PAGE_USERS_${pkg} "${component}")
      endif()
      list(APPEND pending "${dep}")
    endforeach()
  endwhile()
endfunction()

# Joins the list <items> with ", " and starts a new line with <br> where a line
# would become longer than OLP_USED_BY_MAX
function(_olp_join_wrapped var)
  get_property(max GLOBAL PROPERTY OLP_USED_BY_MAX)
  set(text "")
  set(line "")
  foreach(item IN LISTS ARGN)
    if(line STREQUAL "")
      set(line "${item}")
      continue()
    endif()
    string(LENGTH "${line}, ${item}" length)
    if(length GREATER max)
      string(APPEND text "${line},<br>")
      set(line "${item}")
    else()
      string(APPEND line ", ${item}")
    endif()
  endforeach()
  set(${var} "${text}${line}" PARENT_SCOPE)
endfunction()

# ------------------------------------------------------------------------------
# Stores the list of all packages that are not under the MIT license in <var>,
# grouped by license family
function(_olp_page_licenses var)
  # Pairs "<regular expression for the SPDX expression>" "<title of the group>",
  # the first match counts. Everything else goes to "Other licenses".
  set(families
    "WxWindows-exception" "wxWindows Library Licence"
    "^Apache-2[.]0$"      "Apache-2.0"
    "^BSD-"               "BSD"
    "^LGPL-"              "LGPL"
    "^Zlib$"              "Zlib")
  set(other "Other licenses")
  set(titles "")
  _olp_shipped_packages(shipped)
  foreach(pkg IN LISTS shipped)
    get_property(spdx GLOBAL PROPERTY OLP_PKG_${pkg}_LICENSE)
    get_property(name GLOBAL PROPERTY OLP_PKG_${pkg}_TITLE)
    if(spdx STREQUAL "MIT")
      continue()
    endif()
    set(title "")
    set(rest "${families}")
    while(rest AND title STREQUAL "")
      list(POP_FRONT rest regex family)
      if(spdx MATCHES "${regex}")
        set(title "${family}")
      endif()
    endwhile()
    if(title STREQUAL "")
      set(title "${other}")
      string(REPLACE "LicenseRef-" "" spdx "${spdx}")
      string(APPEND name " (${spdx})")
    endif()
    string(MAKE_C_IDENTIFIER "${title}" id)
    if(DEFINED members_${id})
      string(APPEND members_${id} ", ${name}")
    else()
      set(members_${id} "${name}")
      list(APPEND titles "${title}")
    endif()
  endforeach()
  list(SORT titles CASE INSENSITIVE)
  if("${other}" IN_LIST titles)
    list(REMOVE_ITEM titles "${other}")
    list(APPEND titles "${other}")
  endif()
  set(text "")
  foreach(title IN LISTS titles)
    string(MAKE_C_IDENTIFIER "${title}" id)
    string(APPEND text "- **${title}:** ${members_${id}}\n")
  endforeach()
  string(REGEX REPLACE "\n$" "" text "${text}")
  set(${var} "${text}" PARENT_SCOPE)
endfunction()

# ------------------------------------------------------------------------------
# Reads the registry and sets the placeholders of the template in the scope of
# the caller, and <branches> to the packages that are built from a branch
function(_olp_page_content branches)
  _olp_shipped_packages(shipped)
  foreach(pkg IN LISTS shipped)
    get_property(target GLOBAL PROPERTY OLP_PKG_${pkg}_TARGET)
    set_property(GLOBAL PROPERTY OLP_PAGE_PACKAGE_OF_${target} "${pkg}")
    set_property(GLOBAL PROPERTY OLP_PAGE_USERS_${pkg} "")
  endforeach()

  # 1. Find out who uses what. The packages are sorted by name, so the lists of
  # users are sorted, too.
  foreach(pkg IN LISTS shipped)
    get_property(kind GLOBAL PROPERTY OLP_PKG_${pkg}_KIND)
    if(kind STREQUAL "COMPONENT")
      get_property(target GLOBAL PROPERTY OLP_PKG_${pkg}_TARGET)
      get_property(title GLOBAL PROPERTY OLP_PKG_${pkg}_TITLE)
      _olp_collect_users("${target}" "${title}")
    endif()
  endforeach()

  # 2. Create the table rows and find the widest entry of each column. Both
  # kinds of tables get the same widths. Column 1: name, 2: description or users,
  # 3: version
  set(width_1 0)
  set(width_2 0)
  set(width_3 0)
  set(branch_list "")
  set(categories "")
  set(rows_DEPENDENCY "")
  foreach(pkg IN LISTS shipped)
    foreach(field KIND TITLE URL VERSION CATEGORY NOTE)
      get_property(${field} GLOBAL PROPERTY OLP_PKG_${pkg}_${field})
    endforeach()
    if(KIND STREQUAL "COMPONENT")
      get_property(text GLOBAL PROPERTY OLP_PKG_${pkg}_DESCRIPTION)
      list(JOIN text "<br>" text)
    else()
      get_property(users GLOBAL PROPERTY OLP_PAGE_USERS_${pkg})
      if("${users}" STREQUAL "")
        message(WARNING "Project page: no component uses the dependency ${pkg}, "
                "check the add_dependencies() of the package files")
      endif()
      _olp_join_wrapped(text ${users})
    endif()
    _olp_is_branch("${VERSION}" is_branch)
    if(is_branch)
      list(APPEND branch_list "${TITLE} (${VERSION})")
    endif()
    _olp_display_version("${VERSION}" version)
    _olp_max_text_width(width_1 "${TITLE}")
    _olp_max_text_width(width_2 "${text}")
    _olp_max_text_width(width_3 "${version}" CODE)
    set(row "| [${TITLE}](${URL}) | ${text} | `${version}` |\n")

    if(KIND STREQUAL "DEPENDENCY")
      string(APPEND rows_DEPENDENCY "${row}")
      continue()
    endif()
    string(MAKE_C_IDENTIFIER "${CATEGORY}" id)
    if(NOT CATEGORY IN_LIST categories)
      list(APPEND categories "${CATEGORY}")
      set(rows_${id} "")
      set(notes_${id} "")
    endif()
    if(pkg STREQUAL "Lua")
      string(PREPEND rows_${id} "${row}")  # Lua itself comes first
    else()
      string(APPEND rows_${id} "${row}")
    endif()
    if(NOT "${NOTE}" STREQUAL "")
      string(APPEND notes_${id} "\n${NOTE}\n")
    endif()
  endforeach()

  # 3. Put headings, headers and rows together
  foreach(i 1 2 3)
    # The header is bold and must stay the widest entry with every font
    math(EXPR width_${i} "${width_${i}} + 25")
  endforeach()
  _olp_pad_header("Package" ${width_1} name)
  _olp_pad_header("Description" ${width_2} text)
  _olp_pad_header("Version" ${width_3} version)
  set(header "| ${name} | ${text} | ${version} |\n| :-- | :-- | :-- |\n")
  set(components "")
  list(SORT categories)
  foreach(category IN LISTS categories)
    string(MAKE_C_IDENTIFIER "${category}" id)
    _olp_category_emoji("${category}" emoji)
    string(APPEND components
      "### ${emoji} ${category}\n\n${header}${rows_${id}}${notes_${id}}\n")
  endforeach()
  string(REGEX REPLACE "\n+$" "" components "${components}")

  _olp_pad_header("Dependency" ${width_1} name)
  _olp_pad_header("Used by" ${width_2} text)
  set(dependencies "| ${name} | ${text} | ${version} |\n| :-- | :-- | :-- |\n")
  string(APPEND dependencies "${rows_DEPENDENCY}")
  string(REGEX REPLACE "\n+$" "" dependencies "${dependencies}")

  # 4. Number of libraries: all components with a Help Center card except Lua
  # itself, which leaves out ZeroBrane Studio and the extensions for VS Code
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

  _olp_page_licenses(licenses)
  set(OLP_LIBRARY_COUNT "${count}" PARENT_SCOPE)
  set(OLP_COMPONENTS "${components}" PARENT_SCOPE)
  set(OLP_DEPENDENCIES "${dependencies}" PARENT_SCOPE)
  set(OLP_LICENSES "${licenses}" PARENT_SCOPE)
  set(${branches} "${branch_list}" PARENT_SCOPE)
endfunction()

# ------------------------------------------------------------------------------
function(olp_project_page target)
  cmake_parse_arguments(ARG "" "TEMPLATE_DIR;OUTPUT_DIR;PUBLISH_DIR" "" ${ARGN})
  if(ARG_UNPARSED_ARGUMENTS)
    message(FATAL_ERROR "olp_project_page(): unknown arguments: ${ARG_UNPARSED_ARGUMENTS}")
  endif()
  if("${ARG_TEMPLATE_DIR}" STREQUAL "" OR "${ARG_OUTPUT_DIR}" STREQUAL "")
    message(FATAL_ERROR "olp_project_page(): TEMPLATE_DIR and OUTPUT_DIR are required")
  endif()

  if(NOT "${BUILD_ONLY}" STREQUAL "")
    add_custom_target(${target}
      COMMAND ${CMAKE_COMMAND} -E echo
        "Error: the project page needs all packages, configure without BUILD_ONLY"
      COMMAND ${CMAKE_COMMAND} -E false
      VERBATIM)
    return()
  endif()

  if(NOT "${ARG_PUBLISH_DIR}" STREQUAL "")
    # The name is checked, too: in the top folder of the repository the page
    # would overwrite a different README.md
    get_filename_component(name "${ARG_PUBLISH_DIR}" NAME)
    if(NOT IS_DIRECTORY "${ARG_PUBLISH_DIR}" OR NOT name STREQUAL "profile")
      message(FATAL_ERROR "OLP_PROFILE_DIR must be the existing folder 'profile' in "
              "a clone of https://github.com/OneLuaPro/.github, got "
              "'${ARG_PUBLISH_DIR}'")
    endif()
  endif()

  _olp_page_content(branches)
  configure_file("${ARG_TEMPLATE_DIR}/README.md.in" "${ARG_OUTPUT_DIR}/README.md"
    @ONLY NEWLINE_STYLE UNIX)

  set(commands
    COMMAND ${CMAKE_COMMAND} -E copy_directory
      "${ARG_TEMPLATE_DIR}/assets" "${ARG_OUTPUT_DIR}/assets")
  set(result "${ARG_OUTPUT_DIR}")
  if(NOT "${ARG_PUBLISH_DIR}" STREQUAL "")
    list(APPEND commands
      COMMAND ${CMAKE_COMMAND} -E copy_directory
        "${ARG_OUTPUT_DIR}" "${ARG_PUBLISH_DIR}")
    set(result "${ARG_PUBLISH_DIR}")
  endif()
  foreach(branch IN LISTS branches)
    list(APPEND commands COMMAND ${CMAKE_COMMAND} -E echo
      "Warning: built from a branch, set a tag before the release: ${branch}")
  endforeach()
  list(APPEND commands
    COMMAND ${CMAKE_COMMAND} -E echo "Project page written to ${result}")
  add_custom_target(${target} ${commands} VERBATIM)
endfunction()
