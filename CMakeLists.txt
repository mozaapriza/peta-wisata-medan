cmake_minimum_required(VERSION 3.16)

project(PetaWisataMedan VERSION 0.1 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 REQUIRED COMPONENTS Quick QuickControls2)

qt_standard_project_setup(REQUIRES 6.10)

if(EXISTS "${CMAKE_CURRENT_LIST_DIR}/importedcontent/CMakeLists.txt")
    add_subdirectory(${CMAKE_CURRENT_LIST_DIR}/importedcontent)
endif()

qt_add_executable(appPetaWisataMedan
    main.cpp
    WisataManager.h
    WisataManager.cpp
)

qt_add_qml_module(appPetaWisataMedan
    URI PetaWisataMedan
    QML_FILES
        Main.qml
)

set_target_properties(appPetaWisataMedan PROPERTIES
    MACOSX_BUNDLE_GUI_IDENTIFIER com.example.appPetaWisataMedan
    MACOSX_BUNDLE_BUNDLE_VERSION ${PROJECT_VERSION}
    MACOSX_BUNDLE_SHORT_VERSION_STRING ${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR}
    MACOSX_BUNDLE TRUE
    WIN32_EXECUTABLE TRUE
)

target_link_libraries(appPetaWisataMedan
    PRIVATE
        Qt6::Quick
        Qt6::QuickControls2
)

install(TARGETS appPetaWisataMedan
    BUNDLE DESTINATION .
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)