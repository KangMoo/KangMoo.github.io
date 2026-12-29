# 블로그를 /blog로 옮긴 뒤 도메인 루트에 둘 파일을 만든다.
# 예전 글 주소는 새 주소로 넘기고, 예전 방문자에게 남은 서비스 워커는 해제한다.
# 사용법: ruby tools/build-root.rb <루트 디렉터리> <baseurl>   예: ruby tools/build-root.rb _site /blog

require "erb"
require "fileutils"

HOST = "https://kangmoo.github.io"
SHARED_FILES = %w[404.html feed.xml robots.txt].freeze

# 도메인 전체를 가로채던 /sw.min.js를 대체한다. 삭제하면 예전 방문자는 계속 옛 화면을 본다.
UNREGISTER_WORKER = <<~JS
  self.addEventListener("install", () => self.skipWaiting());
  self.addEventListener("activate", (event) => {
    event.waitUntil(
      caches.keys()
        .then((keys) => Promise.all(keys.map((key) => caches.delete(key))))
        .then(() => self.registration.unregister())
    );
  });
JS

def redirect_page(target, verification)
  <<~HTML
    <!DOCTYPE html>
    <html lang="ko">
      <head>
        <meta charset="utf-8">
        <title>KangMoo's Blog</title>
        #{verification}
        <link rel="canonical" href="#{HOST}#{target}">
        <script>location.replace("#{target}" + location.search + location.hash);</script>
        <meta http-equiv="refresh" content="0; url=#{target}">
      </head>
      <body><a href="#{target}">#{HOST}#{target}</a></body>
    </html>
  HTML
end

root, baseurl = ARGV
abort "Usage: ruby tools/build-root.rb <root> <baseurl>" unless root && baseurl&.start_with?("/")

blog = File.join(root, baseurl)
home = File.read(File.join(blog, "index.html"), encoding: "UTF-8")
verification = home[/<meta name="google-site-verification"[^>]*>/]

Dir.glob("**/index.html", base: blog).each do |page|
  directory = page.delete_suffix("index.html")
  path = directory.split("/").map { |name| ERB::Util.url_encode(name) + "/" }.join
  FileUtils.mkdir_p(File.join(root, directory))
  File.write(File.join(root, page), redirect_page("#{baseurl}/#{path}", verification))
end

SHARED_FILES.each { |name| FileUtils.cp(File.join(blog, name), File.join(root, name)) }
File.write(File.join(root, "sw.min.js"), UNREGISTER_WORKER)
