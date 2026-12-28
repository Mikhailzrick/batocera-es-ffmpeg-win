# Copie le SDK FFmpeg dans output/<arch>/{bin,lib,include}
set(SDK "${INSTALL_ROOT}/${TRIPLET}")
set(OUT "${ROOT}/output/${ARCH}")

file(GLOB dlls "${SDK}/bin/av*.dll" "${SDK}/bin/sw*.dll")
file(GLOB libs "${SDK}/lib/av*.lib" "${SDK}/lib/sw*.lib")
file(GLOB headers LIST_DIRECTORIES true "${SDK}/include/libav*" "${SDK}/include/libsw*")
if(NOT dlls OR NOT libs OR NOT headers)
  message(FATAL_ERROR "SDK FFmpeg incomplet dans ${SDK}")
endif()

# On ne vide que l'architecture en cours, l'autre est conservée.
file(REMOVE_RECURSE "${OUT}")
file(COPY ${dlls} DESTINATION "${OUT}/bin")
file(COPY ${libs} DESTINATION "${OUT}/lib")
file(COPY ${headers} DESTINATION "${OUT}/include")
message(STATUS "SDK ${ARCH} copié dans ${OUT}")
