# ------------------------------------------------------------------------------
# winflexbison
# Build prerequisite for lua-ffi only, not included in OLP distribution
#
# NOTICE Use MSVC at all cost here, as IntelLLVM is not able to compile
#
# Since 2.5.26 the default target also builds a test suite of more than 100
# programs, without an option to switch it off. So only win_flex and win_bison
# are built, and "cmake --install" replaces the target "install", which would
# build the tests, too.
#
set(WINFLEXBISON_VER "v2.5.26")
ExternalProject_Add(winflexbison
  PREFIX ${PROJECT_NAME}/winflexbison
  GIT_REPOSITORY https://github.com/lexxmark/winflexbison.git
  GIT_TAG ${WINFLEXBISON_VER}
  GIT_PROGRESS FALSE
  CMAKE_ARGS
  "-Wno-dev"
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_BUILDROOT}/bin"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=cl.exe"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=/O2 /Ob2 /DNDEBUG" 
  ${GENERATOR_ARGS}
  BUILD_COMMAND ${CMAKE_COMMAND} --build <BINARY_DIR> --target win_flex win_bison
  INSTALL_COMMAND ${CMAKE_COMMAND} --install <BINARY_DIR>
)
# Package registration
olp_package(winflexbison VERSION ${WINFLEXBISON_VER}
  KIND BUILD_TOOL)
