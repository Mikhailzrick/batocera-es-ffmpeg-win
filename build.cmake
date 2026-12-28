# Usage (Developer PowerShell de Visual Studio) :
#   cmake -P build.cmake              -> x64
#   cmake -DARCH=x86 -P build.cmake   -> x86
cmake_minimum_required(VERSION 3.20)
if(NOT DEFINED ARCH)
  set(ARCH x64)
endif()
if(NOT ARCH MATCHES "^(x64|x86)$")
  message(FATAL_ERROR "ARCH doit valoir x64 ou x86")
endif()
set(TRIPLET ${ARCH}-windows-es)
set(ROOT "${CMAKE_CURRENT_LIST_DIR}")
set(VCPKG "${ROOT}/vcpkg")
set(COMMIT 66627352a6f9913c1e29d5776c1df82d8730e824) # port ffmpeg 9.1

if(ROOT MATCHES " ")
  message(FATAL_ERROR "FFmpeg refuse les espaces dans le chemin : ${ROOT}")
endif()
find_program(GIT git REQUIRED)

function(run)
  execute_process(COMMAND ${ARGV} WORKING_DIRECTORY "${VCPKG}" COMMAND_ERROR_IS_FATAL ANY)
endfunction()

# 1. vcpkg figé sur un commit précis
if(NOT EXISTS "${VCPKG}/ports/ffmpeg/portfile.cmake")
  file(MAKE_DIRECTORY "${VCPKG}")
  run("${GIT}" init -q)
  run("${GIT}" fetch --depth 1 https://github.com/microsoft/vcpkg.git ${COMMIT})
  run("${GIT}" checkout -q FETCH_HEAD)
endif()
if(WIN32 AND NOT EXISTS "${VCPKG}/vcpkg.exe")
  run(cmd /c bootstrap-vcpkg.bat -disableMetrics)
endif()

# 2. Overlay port : copie du port officiel + options du fichier "flags"
file(REMOVE_RECURSE "${ROOT}/overlay")
file(COPY "${VCPKG}/ports/ffmpeg" DESTINATION "${ROOT}/overlay")
set(PORTFILE "${ROOT}/overlay/ffmpeg/portfile.cmake")
file(READ "${PORTFILE}" content)
set(marker "set(OPTIONS_DEBUG \"--disable-optimizations")
string(FIND "${content}" "${marker}" pos)
if(pos EQUAL -1)
  message(FATAL_ERROR "Point d'insertion introuvable dans portfile.cmake")
endif()
# Placé après toutes les options du port : la dernière option l'emporte.
set(extra "string(APPEND OPTIONS \" --disable-programs --disable-encoders --disable-muxers --disable-d3d12va --disable-mediafoundation\")\n\n")
string(REPLACE "${marker}" "${extra}${marker}" content "${content}")
file(WRITE "${PORTFILE}" "${content}")

if(NOT WIN32)
  message(STATUS "Overlay généré (compilation uniquement sous Windows)")
  return()
endif()

# 3. Compilation
# Un dossier par architecture : sinon vcpkg supprimerait les paquets de l'autre.
set(INSTALL_ROOT "${ROOT}/vcpkg_installed")
if(ARCH STREQUAL "x86")
  set(INSTALL_ROOT "${ROOT}/vcpkg_installed_x86")
endif()
execute_process(
  COMMAND "${VCPKG}/vcpkg.exe" install
          --vcpkg-root=${VCPKG}
          --triplet=${TRIPLET}
          --x-install-root=${INSTALL_ROOT}
          --overlay-triplets=${ROOT}/triplets
          --overlay-ports=${ROOT}/overlay
  WORKING_DIRECTORY "${ROOT}"
  COMMAND_ERROR_IS_FATAL ANY)
include("${ROOT}/export.cmake")
