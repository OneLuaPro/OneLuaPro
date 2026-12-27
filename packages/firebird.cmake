# ------------------------------------------------------------------------------
# firebird - static client library (fbclient_static.lib) for luasql.firebird
#
# Built with Firebird's own scripts (MSVC, MSBuild). v5.0.5 is the first release
# with the optional static client build. Its config files, scripts and the
# rename of all non-public symbols (__fbclient_ prefix, done by
# fix_fbclient_static.bat) are Firebird's, see doc/README.StaticClient.md.
#
# What the application has to link: fbclient_static.lib, tomcrypt.lib,
# tommath.lib, and the system libraries (at least ws2_32 and mpr). decnumber is
# merged into fbclient_static.lib.
set(FIREBIRD_VER "v5.0.5")

# fix_fbclient_static.bat needs llvm-ar, llvm-nm and llvm-objcopy in the PATH.
# The Intel oneAPI compiler brings them, in the folder "compiler" below the
# folder of icx.
get_filename_component(FIREBIRD_ICX_BIN "${CMAKE_C_COMPILER}" DIRECTORY)
set(FIREBIRD_LLVM_DIR "${FIREBIRD_ICX_BIN}/compiler")
foreach(FIREBIRD_TOOL llvm-ar llvm-nm llvm-objcopy)
  if(NOT EXISTS "${FIREBIRD_LLVM_DIR}/${FIREBIRD_TOOL}.exe")
    message(FATAL_ERROR
      "firebird: ${FIREBIRD_TOOL}.exe not found in ${FIREBIRD_LLVM_DIR}")
  endif()
endforeach()
file(TO_NATIVE_PATH "${FIREBIRD_LLVM_DIR}" FIREBIRD_LLVM_DIR_NATIVE)

# Build wrapper: sets the PATH for the llvm tools, runs the client-only build
# without the installer (JUSTBUILD: no packaging, so no sed is needed) and
# checks the result, because run_all.bat does not always report a failure.
# %1 is the source directory.
# FB_PROCESSOR_ARCHITECTURE, PROCESSOR_ARCHITECTURE: setenvvar.bat takes the
# platform and the compiler environment from PROCESSOR_ARCHITECTURE, which is x86
# in a 32-bit cmd.exe (started by a 32-bit process through ninja), so the build
# would be Win32. Forced to x64 here.
# _CL_: cl.exe appends it to its command line, so these options win:
# - /MT: Firebird's property sheets set /MD (MultiThreadedDLL); everything else
#   in OneLuaPro uses the static runtime. cl prints the harmless warning D9025.
# - _WIN32_WINNT 0x0601 (Windows 7; in _CL_ the sign # stands for =): Firebird 5
#   does not set it. With the default (newest) target it calls
#   GetCurrentThreadStackLimits(), which Windows 7 does not have, and
#   luasql.firebird could not be loaded there. A few sources define an older
#   value themselves, cl prints the harmless warning C4005 for them.
file(WRITE "${CMAKE_CURRENT_BINARY_DIR}/firebird-build.bat"
  "@echo off\r\n"
  "set \"PATH=${FIREBIRD_LLVM_DIR_NATIVE};%PATH%\"\r\n"
  "set FB_PROCESSOR_ARCHITECTURE=AMD64\r\n"
  "set PROCESSOR_ARCHITECTURE=AMD64\r\n"
  "set \"_CL_=/MT /D_WIN32_WINNT#0x0601\"\r\n"
  "cd /d \"%~1\\builds\\win32\" || exit /b 1\r\n"
  "call run_all.bat CLIENT_ONLY=STATIC JUSTBUILD\r\n"
  "if errorlevel 1 exit /b 1\r\n"
  "if not exist \"%~1\\output_x64_release\\lib\\fbclient_static_ms.lib\" exit /b 1\r\n"
  "exit /b 0\r\n"
)
file(TO_NATIVE_PATH "${CMAKE_CURRENT_BINARY_DIR}/firebird-build.bat"
  FIREBIRD_BUILD_BAT)

ExternalProject_Add(firebird
  PREFIX ${PROJECT_NAME}/firebird
  GIT_REPOSITORY https://github.com/FirebirdSQL/firebird.git
  GIT_TAG ${FIREBIRD_VER}
  GIT_SHALLOW TRUE
  GIT_PROGRESS FALSE
  # No submodules (vcpkg is not needed)
  GIT_SUBMODULES ""
  UPDATE_COMMAND ""
  # Firebird builds in its own tree (temp\, output_x64_release\)
  BUILD_IN_SOURCE TRUE
  # make_all.bat calls "timeout 1", which refuses to run without a
  # console ("Input redirection is not supported"). Ninja gives the step the
  # terminal with this option. Needs an interactive console.
  USES_TERMINAL_BUILD TRUE
  CONFIGURE_COMMAND ""
  BUILD_COMMAND cmd /c ${FIREBIRD_BUILD_BAT} <SOURCE_DIR>
  INSTALL_COMMAND
  ${CMAKE_COMMAND} -E make_directory
  "${ONELUAPRO_BUILDROOT}/include" "${ONELUAPRO_BUILDROOT}/lib"
  COMMAND ${CMAKE_COMMAND} -E copy_directory
  "<SOURCE_DIR>/output_x64_release/include" "${ONELUAPRO_BUILDROOT}/include"
  COMMAND ${CMAKE_COMMAND} -E copy
  "<SOURCE_DIR>/output_x64_release/lib/fbclient_static_ms.lib"
  "${ONELUAPRO_BUILDROOT}/lib/fbclient_static.lib"
  COMMAND ${CMAKE_COMMAND} -E copy
  "<SOURCE_DIR>/extern/libtomcrypt/lib/x64/Release/tomcrypt.lib"
  "${ONELUAPRO_BUILDROOT}/lib"
  COMMAND ${CMAKE_COMMAND} -E copy
  "<SOURCE_DIR>/extern/libtommath/lib/x64/Release/tommath.lib"
  "${ONELUAPRO_BUILDROOT}/lib"
)
# Package registration
olp_package(firebird VERSION ${FIREBIRD_VER}
  KIND DEPENDENCY LICENSE "Interbase-1.0 AND LicenseRef-IDPL-1.0"
  TITLE "Firebird client"
  URL https://github.com/FirebirdSQL/firebird
  DESCRIPTION "Firebird client library")
# licenses/Firebird.txt: notices of third-party code that are only in the
# headers of the source files. Compare them after an update of Firebird.
olp_license_files(firebird
  builds/install/misc/IPLicense.txt
  builds/install/misc/IDPLicense.txt
  extern/decNumber/ICU-license.html
  extern/libtomcrypt/LICENSE
  extern/libtommath/LICENSE
  "${CMAKE_CURRENT_SOURCE_DIR}/packages/licenses/Firebird.txt")
