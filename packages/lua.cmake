# ------------------------------------------------------------------------------
# Lua interpreter, libs and all basic stuff
set(LUA_VER "origin/main")
# set(LUA_VER "v5.5.1-0")
# Enforce IPO with Intel compiler for Lua interpreter binaries
if(CMAKE_C_COMPILER_ID STREQUAL "IntelLLVM" AND NOT SUPERBUILD_IPO_OPTS)
  set(LUA_IPO_OPTS "/Qipo /Qopt-report:2")
else()
  set(LUA_IPO_OPTS "${SUPERBUILD_IPO_OPTS}")
endif()
ExternalProject_Add(lua
  PREFIX ${PROJECT_NAME}/lua
  GIT_REPOSITORY https://github.com/OneLuaPro/lua.git
  GIT_TAG ${LUA_VER}
  GIT_SHALLOW TRUE
  GIT_PROGRESS FALSE
  CMAKE_ARGS
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_BUILDROOT}"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_C_FLAGS} ${LUA_IPO_OPTS}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${LUA_IPO_OPTS}"
  "-DCMAKE_SHARED_LINKER_FLAGS=${SUPERBUILD_SHARED_LINKER_FLAGS} ${LUA_IPO_OPTS}"
  "-DCMAKE_STATIC_LINKER_FLAGS=${SUPERBUILD_STATIC_LINKER_FLAGS}"
  ${GENERATOR_ARGS}
)
ExternalProject_Add_Step(lua post_install
  # Lua itself is installed into ONELUAPRO_BUILDROOT, where other packages find
  # it. Put only its own files into the distribution, never the whole folder
  # ONELUAPRO_BUILDROOT/bin: it also holds the programs of other packages.
  COMMENT "Installing lua into ${ONELUAPRO_PREFIX}"
  DEPENDEES install
  # Component "bin": interpreters, compiler, Lua DLL and lib/3rdparty
  COMMAND ${CMAKE_COMMAND} --install <BINARY_DIR> --config $<CONFIG>
  --prefix ${ONELUAPRO_PREFIX} --component bin
  # copy share/doc/lua
  COMMAND ${CMAKE_COMMAND} -E copy_directory ${ONELUAPRO_BUILDROOT}/share/doc/lua
  ${ONELUAPRO_PREFIX}/share/doc/lua
)
# Package registration
olp_package(Lua VERSION ${LUA_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Core & Language"
  URL https://github.com/OneLuaPro/lua
  REQUIRE NONE
  DESCRIPTION "The Lua 5.5 programming language")
olp_license_files(Lua LICENSE logo/LICENSE.txt)
olp_doc(Lua PATH lua/contents.html
  LABEL "Lua Core Reference")
