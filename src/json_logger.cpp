#include "json_logger.h"

#include <log4cxx/basicconfigurator.h>
#include <log4cxx/file.h>
#include <log4cxx/helpers/exception.h>
#include <log4cxx/logger.h>
#include <log4cxx/propertyconfigurator.h>

void init_logger(const std::string& config_file_path)
{
    log4cxx::LoggerPtr logger(log4cxx::Logger::getLogger("init_logger"));
    log4cxx::File config_file(config_file_path.c_str());
    log4cxx::helpers::Pool pool;
    if (config_file.exists(pool)) {
        log4cxx::PropertyConfigurator::configure(config_file);
        LOG4CXX_INFO(logger, "Configured logger from file " << config_file_path);
    } else {
        log4cxx::BasicConfigurator::configure();
        log4cxx::Logger::getRootLogger()->setLevel(log4cxx::Level::getInfo());
        LOG4CXX_WARN(
            logger,
            "Can't find logger config file " << config_file.getName()
                                             << " Using defaults ");
    }
}
