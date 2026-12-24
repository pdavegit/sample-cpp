#include "json_printer.h"

#include <cctype>
#include <cstdint>
#include <stdexcept>
#include <string>

#include "fastcgi2/component.h"
#include "fastcgi2/component_factory.h"
#include "fastcgi2/config.h"
#include "fastcgi2/handler.h"
#include "fastcgi2/logger.h"
#include "fastcgi2/request.h"
#include "fastcgi2/stream.h"

namespace json_handler
{

namespace {

bool is_json_content_type(const std::string& content_type)
{
    static const char json[] = "application/json";
    const std::size_t json_len = sizeof(json) - 1;
    if (content_type.size() < json_len) {
        return false;
    }
    for (std::size_t i = 0; i < json_len; ++i) {
        if (std::tolower(static_cast<unsigned char>(content_type[i])) != json[i]) {
            return false;
        }
    }
    if (content_type.size() == json_len) {
        return true;
    }
    const char next = content_type[json_len];
    return next == ';' || next == ' ' || next == '\t';
}

void send_json_error(fastcgi::Request *req, unsigned short status, const char *message)
{
    fastcgi::RequestStream stream(req);
    req->setContentType("application/json");
    req->setStatus(status);
    stream << "{\"error\":\"" << message << "\"}\n";
}

}  // namespace

class JsonHandler : virtual public fastcgi::Component, virtual public fastcgi::Handler
{
public:
    JsonHandler(fastcgi::ComponentContext *context);
    ~JsonHandler() override = default;
    void onLoad() override;
    void onUnload() override;
    void handleRequest(fastcgi::Request *req, fastcgi::HandlerContext *handlerContext) override;

private:
    fastcgi::Logger *logger_;
};

JsonHandler::JsonHandler(fastcgi::ComponentContext *context)
    : fastcgi::Component(context), logger_(nullptr)
{
}

void JsonHandler::onLoad()
{
    const std::string loggerComponentName =
        context()->getConfig()->asString(context()->getComponentXPath() + "/logger");
    logger_ = context()->findComponent<fastcgi::Logger>(loggerComponentName);
    if (!logger_) {
        throw std::runtime_error("cannot get component " + loggerComponentName);
    }
    logger_->info("json_handler loaded");
}

void JsonHandler::onUnload()
{
    if (logger_) {
        logger_->info("json_handler unloaded");
    }
}

void JsonHandler::handleRequest(fastcgi::Request *req, fastcgi::HandlerContext *)
{
    try {
        if (req->getRequestMethod() != "POST") {
            req->setHeader("Allow", "POST");
            send_json_error(req, 405, "method not allowed");
            return;
        }
        if (!is_json_content_type(req->getContentType())) {
            send_json_error(req, 415, "unsupported media type");
            return;
        }
        fastcgi::DataBuffer buf = req->requestBody();
        if ((req->getContentLength() > 0 &&
             static_cast<std::uint64_t>(req->getContentLength()) > kMaxJsonInputBytes) ||
            buf.size() > kMaxJsonInputBytes) {
            send_json_error(req, 413, "payload too large");
            return;
        }
        std::string s;
        buf.toString(s);
        if (logger_) {
            logger_->info("Input %zu bytes", s.size());
        }
        JsonPrinter p(std::move(s));
        const std::string pretty = p.print();
        fastcgi::RequestStream stream(req);
        req->setContentType("application/json");
        req->setStatus(200);
        stream << pretty << '\n';
    } catch (const std::exception&) {
        send_json_error(req, 400, "invalid JSON");
    }
}

FCGIDAEMON_REGISTER_FACTORIES_BEGIN()
FCGIDAEMON_ADD_DEFAULT_FACTORY("json_handler", JsonHandler)
FCGIDAEMON_REGISTER_FACTORIES_END()

}
