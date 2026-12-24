# ------------------------------------------------------------------------------
# luacheck
#set(LUACHECK_VER "origin/master")
set(LUACHECK_VER "v1.2.0-48-g8089bcc")
ExternalProject_Add(luacheck
  PREFIX ${PROJECT_NAME}/luacheck
  GIT_REPOSITORY https://github.com/OneLuaPro/luacheck.git
  GIT_TAG ${LUACHECK_VER}
  GIT_PROGRESS FALSE
  CMAKE_ARGS "-DLUA_HINTS=${ONELUAPRO_BUILDROOT}"
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_PREFIX}"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_CXX_COMPILER=${CMAKE_CXX_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_CXX_FLAGS=${SUPERBUILD_CXX_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_STATIC_LINKER_FLAGS=${SUPERBUILD_STATIC_LINKER_FLAGS}"
  ${GENERATOR_ARGS}
)
add_dependencies(luacheck lua argparse luafilesystem lanes)
# Package registration
olp_package(luacheck VERSION ${LUACHECK_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Development Tools"
  URL https://github.com/OneLuaPro/luacheck
  REQUIRE NONE
  DESCRIPTION "Static analyzer and linter")
olp_license_files(luacheck
  LICENSE
  src/luacheck/vendor/sha1/LICENSE
  logo/LICENSE.txt)
olp_doc(luacheck PATH luacheck/index.html
  LABEL "Static Analysis & Linter")
