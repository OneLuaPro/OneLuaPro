# ------------------------------------------------------------------------------
# libuv - unaltered, original, locally patched
if(CMAKE_C_COMPILER_ID STREQUAL "IntelLLVM")
  set(INTEL_DISABLED_WARNINGS
    "/clang:-Wno-unused-function"
    "/clang:-Wno-unused-variable"
    "/clang:-Wno-unused-but-set-variable"
    "/clang:-Wno-missing-braces"
  )
  list(JOIN INTEL_DISABLED_WARNINGS " " EXTRA_INTEL_FLAGS)
else()
  set(EXTRA_INTEL_FLAGS "")
endif()
set(LIBUV_VER "v1.52.1")
ExternalProject_Add(libuv
  PREFIX ${PROJECT_NAME}/libuv
  GIT_REPOSITORY https://github.com/libuv/libuv.git
  GIT_TAG ${LIBUV_VER}
  GIT_PROGRESS FALSE
  PATCH_COMMAND ${CMAKE_COMMAND} -DGIT=git "-DPATCH_FILE=${CMAKE_CURRENT_SOURCE_DIR}/packages/libuv.patch" -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ApplyPatchOnce.cmake"
  CMAKE_ARGS
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_BUILDROOT}"
  "-DBUILD_TESTING=OFF"
  "-DLIBUV_BUILD_SHARED=OFF"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_C_FLAGS} ${EXTRA_INTEL_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_STATIC_LINKER_FLAGS=${SUPERBUILD_STATIC_LINKER_FLAGS}"
  ${GENERATOR_ARGS}
)
# Package registration
olp_package(libuv VERSION ${LIBUV_VER}
  KIND DEPENDENCY LICENSE MIT
  URL https://github.com/libuv/libuv
  DESCRIPTION "Asynchronous I/O")
olp_license_files(libuv LICENSE LICENSE-extra)
