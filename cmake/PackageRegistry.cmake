# ------------------------------------------------------------------------------
# PackageRegistry.cmake - central registration of the packages of the superbuild
#
# Every package file (packages/*.cmake) registers itself once, and each of its
# Help Center cards separately. Help Center, license file and project page all
# read this registry, so the data of a package is maintained in one place.
#
#   olp_package(<name> VERSION <version> [CATEGORY <category>])
#
#     <name>    Display name of the package, e.g. "LuaFileSystem". It is the key
#               for all other data of the package and must be unique.
#     VERSION   The version that is built, normally ${<PKG>_VER}.
#     CATEGORY  Help Center category. Required for packages with cards. Must be
#               one of the categories of the table below, which also gives the
#               emoji of the category.
#
#   olp_doc(<package> PATH <path> LABEL <label> [NAME <name>])
#
#     Adds a card to the Help Center. Version and category come from the
#     package, which must be registered before with olp_package().
#     PATH      Document, relative to share/doc of the distribution.
#     LABEL     Title of the card.
#     NAME      Name shown on the card, if it differs from the package name
#               (e.g. "re" for a second card of LPeg).
#
#   olp_help_center_cards(<var>)
#
#     Stores the HTML of all cards, grouped by category, in <var>. Categories
#     are sorted alphabetically, cards by label (case-insensitive); the card
#     "Lua Core Reference" comes first in its category.
#
# Example:
#   olp_package(wxLua VERSION ${WXLUA_VER} CATEGORY "GUI Development")
#   olp_doc(wxLua PATH wxLua/wxlua.html    LABEL "wxLua User Manual")
#   olp_doc(wxLua PATH wxLua/wxluaref.html LABEL "wxLua API Reference")
#
# Errors (FATAL_ERROR): a package registered twice, a missing VERSION, an
# unknown category, a card without category, a card of an unregistered package.
#
# With BUILD_ONLY only the selected package files are included, so only the
# selected packages are registered.
# ------------------------------------------------------------------------------
cmake_policy(VERSION 3.15)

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
  cmake_parse_arguments(ARG "" "VERSION;CATEGORY" "" ${ARGN})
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
  if(DEFINED ARG_CATEGORY)
    _olp_category_emoji("${ARG_CATEGORY}" emoji)
    if("${emoji}" STREQUAL "")
      message(FATAL_ERROR "olp_package(${name}): unknown CATEGORY '${ARG_CATEGORY}', "
              "add it to the table in cmake/PackageRegistry.cmake")
    endif()
  endif()
  set_property(GLOBAL APPEND PROPERTY OLP_PACKAGES "${name}")
  set_property(GLOBAL PROPERTY OLP_PKG_${name}_VERSION "${ARG_VERSION}")
  set_property(GLOBAL PROPERTY OLP_PKG_${name}_CATEGORY "${ARG_CATEGORY}")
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
    message(FATAL_ERROR "olp_doc(${package}): the package has no CATEGORY")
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
