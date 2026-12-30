cmake_minimum_required(VERSION 3.23)
project(motions C)

include(../../cmake/axon.cmake)

axon_add_plugin(motions plugin.c)
