# ------------------------------------------------------------------------------
# luadaqmx
#set(LUADAQMX_VER "origin/master")
set(LUADAQMX_VER "v0.1.4")
ExternalProject_Add(luadaqmx
  PREFIX ${PROJECT_NAME}/luadaqmx
  GIT_REPOSITORY https://github.com/OneLuaPro/luadaqmx.git
  GIT_TAG ${LUADAQMX_VER}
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
add_dependencies(luadaqmx lua)
# Package registration
olp_package(luadaqmx VERSION ${LUADAQMX_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Hardware & System Interfaces"
  URL https://github.com/OneLuaPro/luadaqmx
  REQUIRE luadaqmx
  DESCRIPTION "Digital I/O via NI-DAQmx")
# licenses/NI-DAQmx.txt: copyright notice that the license of NI-DAQmx asks for.
olp_license_files(luadaqmx
  LICENSE
  "${CMAKE_CURRENT_SOURCE_DIR}/packages/licenses/NI-DAQmx.txt")
olp_doc(luadaqmx PATH luadaqmx/luadaqmx.html
  LABEL "NI-DAQmx Hardware Interface")
