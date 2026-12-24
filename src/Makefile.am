pkglib_LTLIBRARIES = json_handler.la

json_handler_la_SOURCES = json_handler.cpp json_printer.cpp
json_handler_la_LDFLAGS = -module
json_handler_la_LIBADD = /usr/app/lib/libfastcgi-daemon2.la

AM_CPPFLAGS = -I/usr/app/include
AM_CXXFLAGS = -std=c++14 -Wall -Wextra -pthread -Wno-deprecated-declarations
AM_LDFLAGS =
