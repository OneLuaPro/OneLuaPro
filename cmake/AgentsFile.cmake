# ------------------------------------------------------------------------------
# AgentsFile.cmake - generates AGENTS.md, the guide for AI assistants
#
#   olp_agents_file(<file> <template>)
#
#     Fills <template> with the data of all registered packages
#     (cmake/PackageRegistry.cmake) and writes the result to <file>, which is
#     part of the distribution. It tells an AI assistant how to write programs
#     for OneLuaPro: rules, which package for which task, tested examples and
#     the names for require(). Call it after all packages are registered.
#
#     With BUILD_ONLY not all packages are registered. Then no file is written.
#
# Placeholders of the template:
#   @ONELUAPRO_VERSION@  Version of the distribution, set by the caller.
#   @LUA_VERSION@        Version of Lua, set by the caller.
#   @OLP_LIBRARY_COUNT@  Number of Lua libraries, as on the project page.
#   @OLP_AGENTS_PACKAGES@
#                        One heading and one table per category with all packages
#                        of KIND COMPONENT: names for require() (REQUIRE),
#                        DESCRIPTION, version and manuals (PATH of olp_doc()).
# ------------------------------------------------------------------------------
cmake_policy(VERSION 3.15)
include(PackageRegistry)
include(ProjectPage)  # _olp_display_version()

function(olp_agents_file file template)
  if(NOT "${BUILD_ONLY}" STREQUAL "")
    return()
  endif()

  # Manuals of each package, a file with several cards only once
  get_property(count GLOBAL PROPERTY OLP_DOC_COUNT)
  math(EXPR last "${count} - 1")
  foreach(i RANGE 0 ${last})
    get_property(pkg GLOBAL PROPERTY OLP_DOC_${i}_PACKAGE)
    get_property(path GLOBAL PROPERTY OLP_DOC_${i}_PATH)
    string(MAKE_C_IDENTIFIER "${pkg}" id)
    if(NOT "`${path}`" IN_LIST manuals_${id})
      list(APPEND manuals_${id} "`${path}`")
    endif()
  endforeach()

  set(categories "")
  _olp_shipped_packages(shipped)
  foreach(pkg IN LISTS shipped)
    foreach(field KIND TITLE VERSION CATEGORY DESCRIPTION REQUIRE)
      get_property(${field} GLOBAL PROPERTY OLP_PKG_${pkg}_${field})
    endforeach()
    if(NOT KIND STREQUAL "COMPONENT")
      continue()
    endif()
    string(MAKE_C_IDENTIFIER "${pkg}" id)
    list(JOIN manuals_${id} ", " manuals)
    list(TRANSFORM REQUIRE REPLACE "^.+$" "`\\0`")
    list(JOIN REQUIRE ", " modules)
    list(JOIN DESCRIPTION " " text)
    _olp_display_version("${VERSION}" version)
    set(row "| ${TITLE} | ${modules} | ${text} | ${version} | ${manuals} |\n")

    string(MAKE_C_IDENTIFIER "${CATEGORY}" id)
    if(NOT CATEGORY IN_LIST categories)
      list(APPEND categories "${CATEGORY}")
      set(rows_${id} "")
    endif()
    if(pkg STREQUAL "Lua")
      string(PREPEND rows_${id} "${row}")  # Lua itself comes first
    else()
      string(APPEND rows_${id} "${row}")
    endif()
  endforeach()

  set(text "")
  list(SORT categories)
  foreach(category IN LISTS categories)
    string(MAKE_C_IDENTIFIER "${category}" id)
    string(APPEND text "### ${category}\n\n"
      "| Package | `require` | Purpose | Version | Manual |\n"
      "| --- | --- | --- | --- | --- |\n${rows_${id}}\n")
  endforeach()
  string(REGEX REPLACE "\n+$" "" OLP_AGENTS_PACKAGES "${text}")
  _olp_library_count(OLP_LIBRARY_COUNT)
  configure_file("${template}" "${file}" @ONLY NEWLINE_STYLE UNIX)
endfunction()
