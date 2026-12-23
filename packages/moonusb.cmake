# ------------------------------------------------------------------------------
# moonusb
#set(MOONUSB_VER "origin/master")
set(MOONUSB_VER "v0.1-32-ga5786c4")
ExternalProject_Add(moonusb
  PREFIX ${PROJECT_NAME}/moonusb
  GIT_REPOSITORY https://github.com/OneLuaPro/moonusb.git
  GIT_TAG ${MOONUSB_VER}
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
add_dependencies(moonusb lua libusb)
# Package registration
olp_package(moonusb VERSION ${MOONUSB_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Hardware & System Interfaces"
  URL https://github.com/OneLuaPro/moonusb
  REQUIRE moonusb
  DESCRIPTION "USB devices via libusb")
olp_license_files(moonusb LICENSE thirdparty/*-license)
olp_doc(moonusb PATH moonusb/index.html
  LABEL "USB Device Interface (libusb)")
