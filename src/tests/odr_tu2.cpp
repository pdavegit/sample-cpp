#include "json_logger.h"
#include "json_printer.h"

#include <string>

std::string odr_from_tu2()
{
    init_logger("missing-log4cxx.cfg");
    return JsonPrinter("[]").print();
}
