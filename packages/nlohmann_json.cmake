# ------------------------------------------------------------------------------
# nlohmann_json - unaltered, original
set(NLOHMANN_JSON_VER "v3.12.0")
ExternalProject_Add(nlohmann_json
  PREFIX ${PROJECT_NAME}/nlohmann_json
  GIT_REPOSITORY https://github.com/nlohmann/json.git
  GIT_TAG ${NLOHMANN_JSON_VER}
  GIT_SHALLOW TRUE
  GIT_PROGRESS FALSE
  CMAKE_ARGS
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_BUILDROOT}"
  "-DJSON_BuildTests=OFF"
  #
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_CXX_COMPILER=${CMAKE_CXX_COMPILER}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_C_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_CXX_FLAGS=${SUPERBUILD_CXX_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_STATIC_LINKER_FLAGS=${SUPERBUILD_STATIC_LINKER_FLAGS}"
  ${GENERATOR_ARGS}
)
# Package registration
olp_package(nlohmann_json VERSION ${NLOHMANN_JSON_VER}
  KIND DEPENDENCY LICENSE MIT
  TITLE "nlohmann/json"
  URL https://github.com/nlohmann/json
  DESCRIPTION "JSON for C++")
olp_license_files(nlohmann_json LICENSE.MIT LICENSES/Apache-2.0.txt)
