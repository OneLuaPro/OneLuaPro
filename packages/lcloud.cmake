# ------------------------------------------------------------------------------
# lcloud
#set(LCLOUD_VER "origin/master")
set(LCLOUD_VER "v1.0.0")
ExternalProject_Add(lcloud
  PREFIX ${PROJECT_NAME}/lcloud
  GIT_REPOSITORY https://github.com/OneLuaPro/lcloud.git
  GIT_TAG ${LCLOUD_VER}
  GIT_SHALLOW TRUE
  GIT_PROGRESS FALSE
  CMAKE_ARGS "-DLUA_HINTS=${ONELUAPRO_BUILDROOT}"
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_PREFIX}"
  "-DLCLOUD_BUILD_DOC=ON"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_C_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_SHARED_LINKER_FLAGS=${SUPERBUILD_SHARED_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  ${GENERATOR_ARGS}
)
add_dependencies(lcloud lua Lua-cURLv3 lua-openssl ldoc)
# Package registration
olp_package(lcloud VERSION ${LCLOUD_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Networking & Security"
  URL https://github.com/OneLuaPro/lcloud
  REQUIRE lcloud
  DESCRIPTION "Cloud storage: S3, Azure, Google")
olp_doc(lcloud PATH lcloud/index.html
  LABEL "Cloud Storage Access")
