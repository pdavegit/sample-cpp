#include "json_printer.h"

#include <rapidjson/error/en.h>
#include <rapidjson/memorystream.h>
#include <rapidjson/prettywriter.h>
#include <rapidjson/reader.h>
#include <rapidjson/stringbuffer.h>
#include <stdexcept>
#include <string>

namespace {

// PrettyWriter::RawNumber quotes the token as a string. Override it so
// kParseNumbersAsStringsFlag keeps the original number text as a JSON number.
class NumberPreservingPrettyWriter : public rapidjson::PrettyWriter<rapidjson::StringBuffer>
{
public:
    typedef rapidjson::PrettyWriter<rapidjson::StringBuffer> Base;
    explicit NumberPreservingPrettyWriter(rapidjson::StringBuffer& os) : Base(os) {}
    bool RawNumber(const Ch* str, rapidjson::SizeType length, bool copy = false)
    {
        (void)copy;
        PrettyPrefix(rapidjson::kNumberType);
        return Base::WriteRawValue(str, length);
    }
};

}  // namespace

JsonPrinter::JsonPrinter(std::string json_in) : json_in_(std::move(json_in)) {}

std::string JsonPrinter::print() const
{
    if (json_in_.size() > kMaxJsonInputBytes) {
        throw std::runtime_error("JSON input too large");
    }
    // RapidJSON treats '\0' as end-of-stream even with an explicit length, so
    // reject embedded NULs instead of pretty-printing the prefix.
    const std::size_t nul = json_in_.find('\0');
    if (nul != std::string::npos) {
        throw std::runtime_error(
            "JSON parse error at offset " + std::to_string(nul) +
            ": embedded null byte");
    }
    rapidjson::MemoryStream ms(json_in_.data(), json_in_.size());
    rapidjson::StringBuffer buffer;
    NumberPreservingPrettyWriter writer(buffer);
    rapidjson::Reader reader;
    const unsigned flags =
        rapidjson::kParseValidateEncodingFlag |
        rapidjson::kParseNumbersAsStringsFlag |
        rapidjson::kParseIterativeFlag;
    if (!reader.Parse<flags>(ms, writer)) {
        throw std::runtime_error(
            "JSON parse error at offset " +
            std::to_string(reader.GetErrorOffset()) +
            ": " + rapidjson::GetParseError_En(reader.GetParseErrorCode()));
    }
    return buffer.GetString();
}
