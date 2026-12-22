# MIT License
#
# Copyright (c) 2023-2026 The OneLuaPro project authors.
#
# Permission is hereby granted, free of charge, to any person obtaining a copy of
# this software and associated documentation files (the "Software"), to deal in 
# the Software without restriction, including without limitation the rights to 
# use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of
# the Software, and to permit persons to whom the Software is furnished to do so,
# subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all 
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.
#
# ------------------------------------------------------------------------------
# CMake Superbuild for OneLuaPro Distribution as signed installer and ZIP-archive
# ------------------------------------------------------------------------------
# Setup with Visual Studio 17 2022 generator for x64
# ------------------------------------------------------------------------------
# Visual Studio is a mutlti-configuration generator
# https://stackoverflow.com/questions/24460486/
#
# Basic instructions for out-of-source build and install with Intel LLVM
# ----------------------------------------------------------------------
# mkdir build64 && cd build64
# cmake -G "Ninja" -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER=icx -DCMAKE_CXX_COMPILER=icx ..  -DWITH_IPO=OFF -DCODE_SIGN_ID="Open Source Developer"
# cmake --build . > 00_log.txt
# echo %errorlevel%
# cpack
#
# 
# Basic instructions for out-of-source build and install with MSVC
# ----------------------------------------------------------------
# mkdir build64 && cd build64
# cmake .. -G "Visual Studio 17 2022" -A x64 -DCODE_SIGN_ID="Open Source Developer"
# cmake --build . --config Release > 00_log.txt
# echo %errorlevel%
# cpack
#
# After build check return value %errorlevel% (must be 0) and content of 
# 00_log.txt. Suggested search patterns: "fatal", "error ", "error C",
#                                        "warning C", ...
#
# Available architectures are: Win32, x64, ARM, ARM64

# ------------------------------------------------------------------------------
# General definitions
cmake_minimum_required(VERSION 3.31 FATAL_ERROR)

# OneLuaPro Version
set(LUA_VERSION_MAJOR 5)
set(LUA_VERSION_MINOR 5)
set(LUA_VERSION_PATCH 1)
set(ONELUAPRO_RELEASE 1)
set(ONELUAPRO_CANDIDATE "-RC1")	# e.g. "-RC1", leave "" for no RC
set(LUA_VERSION ${LUA_VERSION_MAJOR}.${LUA_VERSION_MINOR}.${LUA_VERSION_PATCH})
set(ONELUAPRO_VERSION ${LUA_VERSION}.${ONELUAPRO_RELEASE})

# ------------------------------------------------------------------------------
# Define project, use languages here only to get default flags
project(OneLuaPro LANGUAGES C CXX VERSION ${ONELUAPRO_VERSION})

# ------------------------------------------------------------------------------
# Statically link the MSVC runtime library (MT/MTd) to eliminate DLL dependencies
# (like VCRUNTIME140.dll) This creates a standalone executable that runs on
# machines without the Visual C++ Redistributable. Used by MSVC and IntelLLVM,
# ignored by all others.
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
# set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>DLL")

# ------------------------------------------------------------------------------
# Preps for MSVC/IntelLLVM
set(GENERATOR_ARGS "")
# MSVC - Visual Studio - Multi-Config Generator
if(CMAKE_GENERATOR_PLATFORM)
  list(APPEND GENERATOR_ARGS "-DCMAKE_GENERATOR_PLATFORM=${CMAKE_GENERATOR_PLATFORM}")
endif()
# IntelLLVM - Ninja - Single Config Generator
if(NOT CMAKE_CONFIGURATION_TYPES)
  list(APPEND GENERATOR_ARGS "-DCMAKE_BUILD_TYPE=${CMAKE_BUILD_TYPE}")
endif()
# Build options
# Warning: IPO leads to extremely long build time. IPO is enforced for the Lua
#          interpreter executables and DLL and typically not needed for the rest
#          of the distribution (exeptions may apply).
option(WITH_IPO "Compile with Interprocedural Optimization" OFF)
set(SUPERBUILD_IPO_OPTS "")
# Prepare compiler flags - get defaults
set(SUPERBUILD_C_FLAGS "${CMAKE_C_FLAGS}")
set(SUPERBUILD_CXX_FLAGS "${CMAKE_CXX_FLAGS}")
set(SUPERBUILD_EXE_LINKER_FLAGS "${CMAKE_EXE_LINKER_FLAGS}")
set(SUPERBUILD_SHARED_LINKER_FLAGS "${CMAKE_SHARED_LINKER_FLAGS}")
set(SUPERBUILD_STATIC_LINKER_FLAGS "${CMAKE_STATIC_LINKER_FLAGS}")
#
if(CMAKE_CXX_COMPILER_ID MATCHES "IntelLLVM")
  # Creates a fat binary with best balance between performance and CPU-support
  set(SUPERBUILD_OPT_FLAGS "/O2 /fp:precise /arch:AVX /QaxCORE-AVX2,CORE-AVX512")
  set(SUPERBUILD_LIGHT_OPT_FLAGS "/O2 /fp:precise")
  ### set(SUPERBUILD_OPT_FLAGS "/O2")
  set(SUPERBUILD_LIGHT_C_FLAGS "${SUPERBUILD_C_FLAGS} ${SUPERBUILD_LIGHT_OPT_FLAGS} /EHsc")
  set(SUPERBUILD_C_FLAGS "${SUPERBUILD_C_FLAGS} ${SUPERBUILD_OPT_FLAGS} /EHsc")
  set(SUPERBUILD_LIGHT_CXX_FLAGS "${SUPERBUILD_CXX_FLAGS} ${SUPERBUILD_LIGHT_OPT_FLAGS} /EHsc")
  set(SUPERBUILD_CXX_FLAGS "${SUPERBUILD_CXX_FLAGS} ${SUPERBUILD_OPT_FLAGS} /EHsc")
  set(SUPERBUILD_EXE_LINKER_FLAGS "${SUPERBUILD_EXE_LINKER_FLAGS} /Qlibs-static")
  set(SUPERBUILD_SHARED_LINKER_FLAGS "${SUPERBUILD_SHARED_LINKER_FLAGS} /Qlibs-static")
  if(WITH_IPO)
    set(SUPERBUILD_IPO_OPTS "/Qipo /Qopt-report:2")
  endif()
elseif(MSVC)
  set(SUPERBUILD_LIGHT_C_FLAGS "${SUPERBUILD_C_FLAGS}")
  set(SUPERBUILD_LIGHT_CXX_FLAGS "${SUPERBUILD_CXX_FLAGS}")
  if(WITH_IPO)
    set(SUPERBUILD_IPO_OPTS "")
  endif()
  # FIXME - add flags here later, if necessary
else()
  message(FATAL_ERROR "ERROR: Compiler Vendor still unknown.")
endif()
message(STATUS "SUPERBUILD_C_FLAGS = ${SUPERBUILD_C_FLAGS}")
message(STATUS "SUPERBUILD_LIGHT_C_FLAGS = ${SUPERBUILD_LIGHT_C_FLAGS}")
message(STATUS "SUPERBUILD_CXX_FLAGS = ${SUPERBUILD_CXX_FLAGS}")
message(STATUS "SUPERBUILD_LIGHT_CXX_FLAGS = ${SUPERBUILD_LIGHT_CXX_FLAGS}")
message(STATUS "SUPERBUILD_IPO_OPTS = ${SUPERBUILD_IPO_OPTS}")
message(STATUS "SUPERBUILD_EXE_LINKER_FLAGS = ${SUPERBUILD_EXE_LINKER_FLAGS}")
message(STATUS "SUPERBUILD_SHARED_LINKER_FLAGS = ${SUPERBUILD_SHARED_LINKER_FLAGS}")
message(STATUS "SUPERBUILD_STATIC_LINKER_FLAGS = ${SUPERBUILD_STATIC_LINKER_FLAGS}")

# Make subdir cmake available as module search path
list(APPEND CMAKE_MODULE_PATH "${CMAKE_CURRENT_LIST_DIR}/cmake")

# Bootstrap and post_installation paths
if (WIN32 AND CMAKE_SIZEOF_VOID_P EQUAL 8)
  set(ONELUAPRO_ARCH "x64")
elseif (WIN32 AND CMAKE_SIZEOF_VOID_P EQUAL 4)
  set(ONELUAPRO_ARCH "Win32")
else()
  message(FATAL_ERROR "Unknown architecture.")
endif()
set(ONELUAPRO_FULL_DISTRO_NAME "OneLuaPro-${ONELUAPRO_VERSION}${ONELUAPRO_CANDIDATE}-${ONELUAPRO_ARCH}")
set(ONELUAPRO_PREFIX "${CMAKE_CURRENT_BINARY_DIR}/${ONELUAPRO_FULL_DISTRO_NAME}")
set(ONELUAPRO_BUILDROOT "${CMAKE_CURRENT_BINARY_DIR}/ONELUAPRO_BUILDROOT")
set(CMAKE_VERBOSE_MAKEFILE OFF)

# ------------------------------------------------------------------------------
# Scan for package files in subdir and include them
include(ExternalProject)
# Package registry: olp_package() and olp_doc() in the package files, each
# package file must register at least one package
include(PackageRegistry)
file(GLOB ONELUAPRO_PACKAGES "packages/*.cmake")
# Partial build: -DBUILD_ONLY="pkg1;pkg2" builds these packages and everything they
# depend on, an unknown name aborts. Empty (default) builds everything.
set(BUILD_ONLY "" CACHE STRING "Build only these packages and their dependencies (empty = all)")
include(PackageSelection)
olp_select_packages(FILES ONELUAPRO_PACKAGES TARGETS ONELUAPRO_PACKAGE_TARGETS ONLY ${BUILD_ONLY})
foreach(PKG ${ONELUAPRO_PACKAGES})
  get_filename_component(BASENAME ${PKG} NAME_WE)
  message(STATUS "Adding OneLuaPro package : ${BASENAME}")
  get_property(_olp_before GLOBAL PROPERTY OLP_PACKAGES)
  include(${PKG})
  get_property(_olp_after GLOBAL PROPERTY OLP_PACKAGES)
  if("${_olp_after}" STREQUAL "${_olp_before}")
    message(FATAL_ERROR "packages/${BASENAME}.cmake does not register a package, "
            "add olp_package() (see cmake/PackageRegistry.cmake)")
  endif()
endforeach()
olp_package_summary()

# ------------------------------------------------------------------------------
if (CODE_SIGN_ID)
  # Findsigntool will define the following variables:
  # signtool_FOUND : True if the system has the signtool executable.
  # signtool_EXECUTABLE : The signtool command executable with full path.
  include(Findsigntool)
  # Export signtool_EXECUTABLE to CPack via adding "CPACK_" prefix
  # The configuration files created by CPack.cmake will contain all the
  # variables that begin with "CPACK_" in the current project.
  set(CPACK_signtool_EXECUTABLE ${signtool_EXECUTABLE})
  # signtool parameters are neede twice - here as well as in SignDllExe.cmake
  include(CodeSignParams)
  if (signtool_EXECUTABLE)
    # --------------------------------------------------------------------------
    # Part 1: signing all *.dll and *.exe files of the distribution
    # --------------------------------------------------------------------------
    add_custom_target(signDllExe ALL
      COMMAND ${CMAKE_COMMAND}
      -DONELUAPRO_PREFIX=${ONELUAPRO_PREFIX}
      -Dsigntool_EXECUTABLE=${signtool_EXECUTABLE}
      -DCODE_SIGN_ID=${CODE_SIGN_ID}
      -P ${CMAKE_CURRENT_SOURCE_DIR}/cmake/SignDllExe.cmake
    )
    # Add deps to this target to enforce file signing is always done last
    foreach (TGT ${ONELUAPRO_PACKAGE_TARGETS})
      add_dependencies(signDllExe ${TGT})
    endforeach()
    # --------------------------------------------------------------------------
    # Part 2: Preparations for signing the installer and de-installer
    #         Found on https://stackoverflow.com/questions/72504366
    #         Original author https://stackoverflow.com/users/4165151/msc
    # --------------------------------------------------------------------------
    # https://gitlab.kitware.com/cmake/community/-/wikis/doc/cpack/NSISAdvancedTips
    # --------------------------------------------------------------------------
    # CPACK_NSIS_FINALIZE_CMD is a variable whose value is to be substituted
    # into the !finalize and !uninstfinalize commands in
    # cmake/modules/NSIS.template.in. This variable is ours. It is not a
    # standard CPACK variable. The name MUST start with CPACK otherwise
    # it will not be defined when cpack runs its configure_file step.
    foreach(param IN LISTS SIGN_PARAMS)
      # Quote the parameters because at least one of them,
      # CODE_SIGN_ID, has spaces. It is easier to quote
      # all of them than determine which have spaces.
      #
      # Insane escaping is needed due to the 2-step process used to
      # configure the final output. First cpack creates CPackConfig.cmake
      # in which the value set here appears, inside quotes, as the
      # argument to a cmake `set` command. That variable's value
      # is then substituted into the output.
      string(APPEND NSIS_SIGN_PARAMS "\\\"${param}\\\" ")
    endforeach()
    # Note 1: cpack/NSIS does not show any output when running signtool,
    # whether it succeeds or fails.
    #
    # Note 2: Do not move the %1 to NSIS.template.in. We need an empty
    # command there when we aren't signing. %1 is replaced by the name
    # of the installer or uninstaller during NSIS compilation.
    set(CPACK_NSIS_FINALIZE_CMD "\\\"${signtool_EXECUTABLE}\\\" sign ${NSIS_SIGN_PARAMS} %1")
    unset(NSIS_SIGN_PARAMS)
    # Export CODE_SIGN_ID to CPack via adding "CPACK_" prefix
    # The configuration files created by CPack.cmake will contain all the
    # variables that begin with "CPACK_" in the current project.
    set(CPACK_CODE_SIGN_ID ${CODE_SIGN_ID})
  else()
    message(FATAL_ERROR "---> No signtool-executable found! <---")
  endif()
else()
  # We're not signing the package so provide a checksum file.
  set(CPACK_PACKAGE_CHECKSUM SHA256)
endif()

# ------------------------------------------------------------------------------
# Generate SHA256 digests of the full OneLuaPro installation and compile them
# into a DLL as resource. 
# Read out all collected build targets
get_directory_property(ALL_EXTERNAL_PROJECTS BUILDSYSTEM_TARGETS)
if (CODE_SIGN_ID)
  # force code signing of all EXE and DLL before hashing
  list(APPEND ALL_EXTERNAL_PROJECTS signDllExe)
endif()
# Create empty dummy project and make it dependent on all ALL_EXTERNAL_PROJECTS.
# This dummy project is the door-opener for the attached external project added
# steps.
ExternalProject_Add(finalize_install
  DOWNLOAD_COMMAND ""
  CONFIGURE_COMMAND ""
  BUILD_COMMAND ""
  INSTALL_COMMAND ""
  DEPENDS ${ALL_EXTERNAL_PROJECTS}
)
# Add first step to dummy project to collect the license texts of all packages in
# share/licenses and THIRD-PARTY-NOTICES.txt. Runs before the checksums are
# created, so that these files are covered by them.
set(LICENSE_MANIFEST "${CMAKE_CURRENT_BINARY_DIR}/license-manifest.cmake")
olp_license_manifest("${LICENSE_MANIFEST}")
ExternalProject_Add_Step(finalize_install collect_licenses
  COMMAND ${CMAKE_COMMAND} -DMANIFEST=${LICENSE_MANIFEST}
  -DTARGET_DIR=${ONELUAPRO_PREFIX}
  -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/CollectLicenses.cmake"
  DEPENDEES install
  DEPENDS "${LICENSE_MANIFEST}"
  "${CMAKE_CURRENT_SOURCE_DIR}/cmake/CollectLicenses.cmake"
  COMMENT "Collecting the license texts of all packages ..."
)
# Add second step to dummy project to create the SHA256 checksums and to compile
# them into a DLL
ExternalProject_Add_Step(finalize_install generate_checksums
  COMMAND ${CMAKE_COMMAND} -DTARGET_DIR=${ONELUAPRO_PREFIX}
  -DSAVETO_DIR=${CMAKE_CURRENT_BINARY_DIR}
  -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/GenerateHashes.cmake"
  DEPENDEES collect_licenses
  COMMENT "Generating SHA256 checksums for all installed data ..."
)
if (CODE_SIGN_ID)
  # Add third step to dummy project for signing the created DLL containing all
  # checksums
  ExternalProject_Add_Step(finalize_install sign_checksum
    COMMAND ${CMAKE_COMMAND}
    -DONELUAPRO_PREFIX=${ONELUAPRO_PREFIX}
    -Dsigntool_EXECUTABLE=${signtool_EXECUTABLE}
    -DCODE_SIGN_ID=${CODE_SIGN_ID}
    -P ${CMAKE_CURRENT_SOURCE_DIR}/cmake/SignChksumDll.cmake
    DEPENDEES generate_checksums
    COMMENT "Signing chksum.dll ..."
  )
endif()

# ------------------------------------------------------------------------------
# Aggreate Documentation into Help Center
# Setup documentation assets directory
string(TIMESTAMP BUILD_DATE "%Y-%m-%d %H:%M")
file(MAKE_DIRECTORY "${ONELUAPRO_PREFIX}/share/doc/assets")
# Copy branding assets
file(COPY "${CMAKE_CURRENT_SOURCE_DIR}/logo/lua-logo-olp-dist.png" 
  DESTINATION "${ONELUAPRO_PREFIX}/share/doc/assets")
file(COPY "${CMAKE_SOURCE_DIR}/cmake/doc-gen/oneluapro.css" 
  DESTINATION "${ONELUAPRO_PREFIX}/share/doc/assets")
# Generate Dashboard Content from the cards registered with olp_doc()
olp_help_center_cards(HUB_CONTENT)

# Create Documentation Launch Pad
configure_file(cmake/doc-gen/hub.html.in
  "${ONELUAPRO_PREFIX}/share/doc/index.html"
  @ONLY)

# Guide for AI assistants
include(AgentsFile)
olp_agents_file("${ONELUAPRO_PREFIX}/AGENTS.md"
  "${CMAKE_CURRENT_SOURCE_DIR}/cmake/doc-gen/AGENTS.md.in")

# ------------------------------------------------------------------------------
# Project page https://github.com/OneLuaPro, created on demand with
#   cmake --build . --target profile
# Must stay below finalize_install, which depends on all targets created before.
set(OLP_PROFILE_DIR "" CACHE PATH
  "Folder 'profile' in a clone of OneLuaPro/.github, the project page is copied to it")
include(ProjectPage)
olp_project_page(profile
  TEMPLATE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/cmake/doc-gen/profile"
  OUTPUT_DIR "${CMAKE_CURRENT_BINARY_DIR}/profile"
  PUBLISH_DIR "${OLP_PROFILE_DIR}")

# ------------------------------------------------------------------------------
# Text for the GitHub release, created on demand with
#   cmake --build . --target release-notes
# Must stay below finalize_install, too.
set(OLP_RELEASE_BASE "" CACHE STRING
  "Tag of the release the release notes compare with (empty = last release)")
include(ReleaseNotes)
olp_release_notes(release-notes
  TEMPLATE "${CMAKE_CURRENT_SOURCE_DIR}/cmake/doc-gen/release-notes.md.in"
  OUTPUT_DIR "${CMAKE_CURRENT_BINARY_DIR}/release-notes"
  BASE "${OLP_RELEASE_BASE}")

# ------------------------------------------------------------------------------
# NSIS Packager
# https://cmake.org/cmake/help/latest/module/CPack.html

set(CPACK_GENERATOR "NSIS64;ZIP;WIX")

# set(CPACK_PACKAGE_NAME "OneLuaPro")
set(CPACK_PACKAGE_NAME ${ONELUAPRO_FULL_DISTRO_NAME})
set(CPACK_PACKAGE_VENDOR "OneLuaPro Organization")
set(CPACK_PACKAGE_HOMEPAGE_URL "https://github.com/OneLuaPro")
set(CPACK_PACKAGE_VERSION_MAJOR ${LUA_VERSION_MAJOR})
set(CPACK_PACKAGE_VERSION_MINOR ${LUA_VERSION_MINOR})
set(CPACK_PACKAGE_VERSION_PATCH ${LUA_VERSION_PATCH}.${ONELUAPRO_RELEASE})

set(CPACK_PACKAGE_INSTALL_DIRECTORY ${CMAKE_PROJECT_NAME})
set(CPACK_INSTALLED_DIRECTORIES ${ONELUAPRO_PREFIX} .)
set(CPACK_PACKAGE_FILE_NAME ${ONELUAPRO_FULL_DISTRO_NAME})
# License page of the installers: license of OneLuaPro and a table of all
# packages with their licenses. The file is also part of the distribution, for
# the users of the ZIP-archive.
set(CPACK_RESOURCE_FILE_LICENSE "${ONELUAPRO_PREFIX}/LICENSE.txt")
olp_license_page("${CPACK_RESOURCE_FILE_LICENSE}"
  "${PROJECT_SOURCE_DIR}/LICENSE.txt")
set(CPACK_STRIP_FILES ON)

# https://cmake.org/cmake/help/latest/cpack_gen/nsis.html
# https://nsis.sourceforge.io/Docs/Modern%20UI/Readme.html
set(CPACK_NSIS_INSTALL_ROOT "$LOCALAPPDATA")
set(CPACK_NSIS_DEFINES "RequestExecutionLevel user")
set(CPACK_NSIS_FINISH_TITLE_3LINES ON)
set(CPACK_NSIS_MODIFY_PATH ON)
#set(CPACK_NSIS_DISPLAY_NAME ${ONELUAPRO_FULL_DISTRO_NAME})
#set(CPACK_NSIS_PACKAGE_NAME ${ONELUAPRO_FULL_DISTRO_NAME})
set(CPACK_NSIS_DISPLAY_NAME ${CPACK_PACKAGE_NAME})
set(CPACK_NSIS_PACKAGE_NAME ${CPACK_PACKAGE_NAME})
set(CPACK_NSIS_MUI_ICON "${PROJECT_SOURCE_DIR}/logo\\\\lua-logo-olp-dist.ico")
set(CPACK_NSIS_MUI_UNIICON "${PROJECT_SOURCE_DIR}/logo\\\\lua-logo-olp-dist.ico")
set(CPACK_NSIS_INSTALLED_ICON_NAME "bin\\\\lua.exe")
set(CPACK_NSIS_ENABLE_UNINSTALL_BEFORE_INSTALL ON)
set(CPACK_NSIS_URL_INFO_ABOUT "https://github.com/OneLuaPro")
set(CPACK_NSIS_MUI_HEADERIMAGE
  "${PROJECT_SOURCE_DIR}/logo\\\\lua-logo-olp-dist-header.bmp")
set(CPACK_NSIS_MUI_WELCOMEFINISHPAGE_BITMAP
  "${PROJECT_SOURCE_DIR}/logo\\\\lua-logo-olp-dist-welcome.bmp")
set(CPACK_NSIS_MUI_UNWELCOMEFINISHPAGE_BITMAP
  "${PROJECT_SOURCE_DIR}/logo\\\\lua-logo-olp-dist-welcome.bmp")
set(CPACK_NSIS_BRANDING_TEXT "https://github.com/OneLuaPro")
set(CPACK_NSIS_MENU_LINKS
  "opt/ZeroBraneStudio/zbstudio.exe" "Lua IDE - ZeroBrane Studio"
  "opt/DistroCheck/DistroCheck.exe" "DistroCheck - Distribution Integrity Checker"
  "bin/lua.exe" "Lua Command Line Interpreter"
  "share/doc/index.html" "OneLuaPro Help Center"  
)

# ------------------------------------------------------------------------------
# WIX
# https://cmake.org/cmake/help/latest/cpack_gen/wix.html
set(CPACK_WIX_UPGRADE_GUID A7B4D8D5-ECF8-43A2-A810-CF803889946E)
set(CPACK_WIX_MAJOR_UPGRADE_ATTRIBUTES
    "AllowSameVersionUpgrades=yes;DowngradeErrorMessage=A version of OneLuaPro is already installed. Please uninstall it first."
)
set(CPACK_WIX_INSTALL_SCOPE "perMachine")
set(CPACK_WIX_UI_DIALOG "${PROJECT_SOURCE_DIR}/logo/WixUIDialogBmp.bmp")
set(CPACK_WIX_UI_BANNER "${PROJECT_SOURCE_DIR}/logo/WixUIBannerBmp.bmp")
set(CPACK_WIX_PRODUCT_ICON "${PROJECT_SOURCE_DIR}/logo/lua-logo-olp-dist.ico")
# Sign MSI-Installer
if (CODE_SIGN_ID)
  set(CPACK_POST_BUILD_SCRIPTS "${CMAKE_CURRENT_SOURCE_DIR}/cmake/SignMSI.cmake")
endif()
# Configure start Menue Folder Name
set(MENU_FOLDER_NAME "${ONELUAPRO_FULL_DISTRO_NAME}")
configure_file(
  "${CMAKE_CURRENT_SOURCE_DIR}/wix/start_menu_folder_name.wxs.in"
  "${CMAKE_CURRENT_BINARY_DIR}/wix/start_menu_folder_name.wxs"
  @ONLY
)
# Add WXS-File for start menue entries
set(CPACK_WIX_EXTRA_SOURCES
  "${CMAKE_CURRENT_SOURCE_DIR}/wix/shortcuts.wxs"
  "${CMAKE_CURRENT_BINARY_DIR}/wix/start_menu_folder_name.wxs"
)
# Add XML-patch file for handling of PATH variable, accepting shortcuts at all
# and for creating a sub-dir in Start Menu for all Module's documentation
set(CPACK_WIX_PATCH_FILE
  "${CMAKE_CURRENT_SOURCE_DIR}/wix/path_patch.xml"
  "${CMAKE_CURRENT_SOURCE_DIR}/wix/shortcuts_patch.xml"
)

# ------------------------------------------------------------------------------
# Include packager and enforce inclusion of runtime system libs
include(CPack)
if(CMAKE_MSVC_RUNTIME_LIBRARY MATCHES "DLL$")
  message(STATUS "Dynamic runtime detected (DLL): Including System Runtime Libraries.")
  include(InstallRequiredSystemLibraries)
else()
  message(STATUS "Static runtime detected (/MT): Skipping InstallRequiredSystemLibraries.")
endif()

# ------------------------------------------------------------------------------
# General Info
# https://gitlab.kitware.com/cmake/community/-/wikis/doc/cpack/PackageGenerators
# https://stackoverflow.com/questions/75915316/		# cmake set path env
# https://cmake.org/cmake/help/latest/cpack_gen/nsis.html
# https://stackoverflow.com/questions/72504366		# sign binaries for install
