# ------------------------------------------------------------------------------
# luasec
#set(LUASEC_VER "origin/master")
set(LUASEC_VER "v1.3.2-17-gcb9e38c")
ExternalProject_Add(luasec
  PREFIX ${PROJECT_NAME}/luasec
  GIT_REPOSITORY https://github.com/OneLuaPro/luasec.git
  GIT_TAG ${LUASEC_VER}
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
add_dependencies(luasec lua luasocket libressl)
# Package registration
olp_package(luasec VERSION ${LUASEC_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Networking & Security"
  URL https://github.com/OneLuaPro/luasec
  REQUIRE ssl ssl.https
  DESCRIPTION "TLS for LuaSocket")
olp_license_files(luasec LICENSE src/luasocket/LICENSE)
olp_doc(luasec PATH luasec/luasec.html
  LABEL "TLS/SSL Communication")
