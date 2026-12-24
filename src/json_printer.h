#ifndef JSON_PRINTER_H
#define JSON_PRINTER_H

#include <cstddef>
#include <string>

const std::size_t kMaxJsonInputBytes = 1024 * 1024;

class JsonPrinter
{
public:
    explicit JsonPrinter(std::string json_in);
    std::string print() const;

private:
    std::string json_in_;
};

#endif
