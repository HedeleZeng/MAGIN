cmake_minimum_required(VERSION 3.22)
project(MAGIN_skeleton LANGUAGES CXX)

find_package(CGAL REQUIRED)
find_package(Eigen3 REQUIRED)
include(CGAL_Eigen3_support)

add_executable(magin_skeleton mesh_contraction.cpp)
target_compile_features(magin_skeleton PRIVATE cxx_std_17)
target_link_libraries(magin_skeleton PRIVATE CGAL::CGAL CGAL::Eigen3_support)
if(MSVC)
    target_compile_options(magin_skeleton PRIVATE /bigobj /fp:strict)
endif()
