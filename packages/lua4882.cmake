# ------------------------------------------------------------------------------
# lua4882
#set(LUA4882_VER "origin/master")
set(LUA4882_VER "v1.2.3")
ExternalProject_Add(lua4882
  PREFIX ${PROJECT_NAME}/lua4882
  GIT_REPOSITORY https://github.com/OneLuaPro/lua4882.git
  GIT_TAG ${LUA4882_VER}
  GIT_PROGRESS FALSE
  CMAKE_ARGS "-DLUA_HINTS=${ONELUAPRO_BUILDROOT}"
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_PREFIX}"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_C_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_SHARED_LINKER_FLAGS=${SUPERBUILD_SHARED_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  ${GENERATOR_ARGS}
)
add_dependencies(lua4882 lua)
# Package registration
olp_package(lua4882 VERSION ${LUA4882_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Hardware & System Interfaces"
  URL https://github.com/OneLuaPro/lua4882
  REQUIRE lua4882
  DESCRIPTION "GPIB instruments via NI-488.2")
# licenses/NI-488.2.txt: copyright notice that the license of NI-488.2 asks for.
olp_license_files(lua4882
  LICENSE
  "${CMAKE_CURRENT_SOURCE_DIR}/packages/licenses/NI-488.2.txt")
olp_doc(lua4882 PATH lua4882/lua4882.html
  LABEL "GPIB Instrumentation Interface")
