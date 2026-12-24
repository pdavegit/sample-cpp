#ifndef JSON_PRINTER_H
#define JSON_PRINTER_H
#include <boost/lexical_cast.hpp>
#include <rapidjson/error/en.h>
#include <rapidjson/memorystream.h>
#include <rapidjson/prettywriter.h>
#include <rapidjson/reader.h>
#include <rapidjson/stringbuffer.h>
#include <cstddef>
#include <stdexcept>
#include <string>
#include <log4cxx/basicconfigurator.h>
#include <log4cxx/file.h>
#include <log4cxx/helpers/exception.h>
#include <log4cxx/logger.h>
#include <log4cxx/propertyconfigurator.h>

using std::string;

const std::size_t kMaxJsonInputBytes = 1024 * 1024;

void init_logger(const string& config_file_path)
{
    // this initializes apache log4cxx version 10.0
    // http://logging.apache.org/log4cxx
    log4cxx::LoggerPtr logger(log4cxx::Logger::getLogger("init_logger"));
    log4cxx::File config_file(config_file_path.c_str());
    log4cxx::helpers::Pool pool;
    if (config_file.exists(pool)) {
        log4cxx::PropertyConfigurator::configure(config_file);
        LOG4CXX_INFO(logger, "Configured logger from file " << config_file_path);
    } else  {
        log4cxx::BasicConfigurator::configure();
        log4cxx::Logger::getRootLogger()->setLevel(log4cxx::Level::getInfo());
        LOG4CXX_WARN(logger, "Can't file logger config file " << config_file.getName() << " Using defaults ");
    }
}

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

class JsonPrinter
{
public:
    JsonPrinter(const string& json_in) : json_in_(json_in) {}
    string print () const {
        // RapidJSON treats '\0' as end-of-stream even with an explicit length, so
        // reject embedded NULs instead of pretty-printing the prefix.
        const std::size_t nul = json_in_.find('\0');
        if (nul != string::npos) {
            throw std::runtime_error(
                string("JSON parse error at offset ") +
                boost::lexical_cast<string>(nul) +
                ": embedded null byte");
        }
        rapidjson::MemoryStream ms(json_in_.data(), json_in_.size());
        rapidjson::StringBuffer buffer;
        NumberPreservingPrettyWriter writer(buffer);
        rapidjson::Reader reader;
        const unsigned flags =
            rapidjson::kParseValidateEncodingFlag | rapidjson::kParseNumbersAsStringsFlag;
        if (!reader.Parse<flags>(ms, writer)) {
            throw std::runtime_error(
                string("JSON parse error at offset ") +
                boost::lexical_cast<string>(reader.GetErrorOffset()) +
                ": " + rapidjson::GetParseError_En(reader.GetParseErrorCode()));
        }
        return buffer.GetString();
    }
private:
    string json_in_;
};

#endif
