# ------------------------------------------------------------------------------
# lua-term
#set(LUA_TERM_VER "origin/master")
set(LUA_TERM_VER "0.8-9-gfb481f6")
ExternalProject_Add(lua-term
  PREFIX ${PROJECT_NAME}/lua-term
  GIT_REPOSITORY https://github.com/OneLuaPro/lua-term.git
  GIT_TAG ${LUA_TERM_VER}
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
add_dependencies(lua-term lua)
# Package registration
olp_package(lua-term VERSION ${LUA_TERM_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Hardware & System Interfaces"
  URL https://github.com/OneLuaPro/lua-term
  REQUIRE term
  DESCRIPTION "Terminal colors and cursor control")
olp_doc(lua-term PATH term/lua-term.html
  LABEL "Terminal & Console Control")
