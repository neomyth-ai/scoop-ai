import Foundation

enum ReaderEngine {
    /// Apple WebKit Content Blocking JSON ruleset (compiled natively by WKContentRuleListStore)
    /// Blocks major ad networks, popups, trackers, and taboola/outbrain clutter before download.
    static let adBlockRulesJSON: String = """
    [
      {
        "trigger": {
          "url-filter": ".*(doubleclick\\\\.net|googlesyndication\\\\.com|googleadservices\\\\.com|adservice\\\\.google\\\\.|pagead2\\\\.googlesyndication|amazon-adsystem\\\\.com|taboola\\\\.com|outbrain\\\\.com|criteo\\\\.(com|net)|adnxs\\\\.com|pubmatic\\\\.com|rubiconproject\\\\.com|openx\\\\.net|casalemedia\\\\.com|mediavine\\\\.com|adthrive\\\\.com|raptive\\\\.com|mgid\\\\.com|revcontent\\\\.com|sharethrough\\\\.com|teads\\\\.tv|smartadserver\\\\.com|moatads\\\\.com|quantserve\\\\.com|scorecardresearch\\\\.com|adsafeprotected\\\\.com|2mdn\\\\.net|adroll\\\\.com|bidswitch\\\\.net|lijit\\\\.com|indexww\\\\.com|yieldmo\\\\.com|triplelift\\\\.com|spotxchange\\\\.com|33across\\\\.com|connatix\\\\.com|primis\\\\.tech|exelator\\\\.com|bluekai\\\\.com|krxd\\\\.net|demdex\\\\.net|omtrdc\\\\.net|hotjar\\\\.com|fullstory\\\\.com|crazyegg\\\\.com|popads\\\\.net|propellerads\\\\.com).*",
          "load-type": ["third-party"],
          "unless-top-url": [
            ".*accounts\\\\.google\\\\.com.*",
            ".*youtube\\\\.com.*",
            ".*instagram\\\\.com.*",
            ".*facebook\\\\.com.*",
            ".*meta\\\\.com.*",
            ".*github\\\\.com.*"
          ]
        },
        "action": { "type": "block" }
      },
      {
        "trigger": {
          "url-filter": ".*(/ads/|/adserver/|/pagead/|/prebid|/gpt\\\\.js|/adsbygoogle|/ad-manager|/sponsored-widget|/banner-ad).*",
          "resource-type": ["script", "image", "raw", "popup"],
          "unless-top-url": [
            ".*accounts\\\\.google\\\\.com.*",
            ".*youtube\\\\.com.*",
            ".*instagram\\\\.com.*",
            ".*facebook\\\\.com.*",
            ".*meta\\\\.com.*"
          ]
        },
        "action": { "type": "block" }
      },
      {
        "trigger": {
          "url-filter": ".*",
          "unless-top-url": [
            ".*accounts\\\\.google\\\\.com.*",
            ".*youtube\\\\.com.*",
            ".*instagram\\\\.com.*",
            ".*facebook\\\\.com.*",
            ".*meta\\\\.com.*"
          ]
        },
        "action": {
          "type": "css-display-none",
          "selector": ".adsbygoogle, ins.adsbygoogle, [id^='google_ads_'], [id^='div-gpt-ad'], [class*='ad-slot'], [class*='ad-banner'], [class*='ad-container'], [class*='ad-wrapper'], [class*='sponsored-content'], [class*='taboola'], [class*='outbrain'], .trc_related_container, .OUTBRAIN, [data-ad-slot], [data-google-query-id], .cookie-banner, #onetrust-banner-sdk, #onetrust-consent-sdk, .qc-cmp2-container, .fc-consent-root, .sp_message_container, [class*='newsletter-popup'], [class*='subscribe-modal'], [class*='paywall-banner']"
        }
      }
    ]
    """

    /// Generates the JavaScript payload that either activates Scoop.AI Clean Article Focus Mode
    /// (preserving all article images, lazy-loaded photos, <video> tags, and YouTube/Vimeo embeds)
    /// or restores the original ad-blocked web page.
    static func cleanModeScript(enabled: Bool, isDark: Bool) -> String {
        let enabledFlag = enabled ? "true" : "false"
        let darkFlag = isDark ? "true" : "false"
        return """
        (function() {
          const CLEAN_ENABLED = \(enabledFlag);
          const IS_DARK = \(darkFlag);
          const HOST = (location.hostname || '').toLowerCase();

          // Interactive web apps / repos / studios keep full interactive layout (ad-blocker still runs)
          const APP_HOSTS = [
            'github.com', 'gist.github.com', 'huggingface.co', 'instagram.com',
            'youtube.com', 'youtu.be', 'vimeo.com', 'x.com', 'twitter.com',
            'reddit.com', 'news.ycombinator.com', 'labs.google', 'runwayml.com',
            'app.runwayml.com', 'klingai.com', 'lumalabs.ai', 'dream-machine.lumalabs.ai',
            'elevenlabs.io', 'comfy.org', 'registry.comfy.org', 'remotion.dev',
            'figma.com', 'canva.com', 'notion.so', 'docs.google.com', 'drive.google.com',
            'news.google.com'
          ];
          const isInteractiveApp = APP_HOSTS.some(h => HOST === h || HOST.endsWith('.' + h));

          function removeReader() {
            const overlay = document.getElementById('__scoop_reader_root');
            if (overlay) overlay.remove();
            const style = document.getElementById('__scoop_reader_style');
            if (style) style.remove();
            document.documentElement.style.overflow = '';
            document.body && (document.body.style.overflow = '');
            document.body && (document.body.style.visibility = '');
            return { applied: false, eligible: !isInteractiveApp };
          }

          // Always dismiss cookie/ad modals even in Original mode
          function scrubClutterInPlace() {
            const clutterSelectors = [
              'ins.adsbygoogle', '.adsbygoogle', '[id^="div-gpt-ad"]', '[id^="google_ads"]',
              '#onetrust-consent-sdk', '#onetrust-banner-sdk', '.qc-cmp2-container', '.fc-consent-root',
              '.sp_message_container', '[class*="ad-unit"]', '[class*="ad-slot"]', '[class*="taboola"]',
              '[class*="outbrain"]', '.OUTBRAIN', '[aria-label*="advertisement" i]'
            ];
            clutterSelectors.forEach(sel => {
              try {
                document.querySelectorAll(sel).forEach(el => el.remove());
              } catch(e) {}
            });
          }

          scrubClutterInPlace();

          if (!CLEAN_ENABLED || isInteractiveApp) {
            return removeReader();
          }

          // Locate the primary article content container
          function findBestArticleNode() {
            const preferredSelectors = [
              'article',
              '[itemprop="articleBody"]',
              '.entry-content',
              '.post-content',
              '.article-content',
              '.article-body',
              '.story-body',
              '.c-entry-content',
              '.duet--article--article-body-component',
              'main article',
              'main'
            ];

            let bestNode = null;
            let bestScore = 0;

            for (const sel of preferredSelectors) {
              const nodes = document.querySelectorAll(sel);
              for (const node of nodes) {
                const text = (node.innerText || '').trim();
                const pCount = node.querySelectorAll('p').length;
                const mediaCount = node.querySelectorAll('img, video, iframe').length;
                if (text.length < 280 && mediaCount < 2) continue;
                const score = text.length + pCount * 90 + mediaCount * 160;
                if (score > bestScore) {
                  bestScore = score;
                  bestNode = node;
                }
              }
            }

            // Fallback: find deepest container holding the most <p> text
            if (!bestNode) {
              const map = new Map();
              document.querySelectorAll('p').forEach(p => {
                const t = (p.innerText || '').trim();
                if (t.length < 40) return;
                const parent = p.parentElement;
                if (!parent) return;
                map.set(parent, (map.get(parent) || 0) + t.length);
              });
              for (const [el, sc] of map.entries()) {
                if (sc > bestScore) {
                  bestScore = sc;
                  bestNode = el;
                }
              }
            }
            return bestNode;
          }

          const sourceNode = findBestArticleNode();
          if (!sourceNode) {
            return { applied: false, eligible: false };
          }

          // Resolve headline, hero image, and byline before cloning
          const h1El = document.querySelector('article h1, main h1, h1');
          const headline = (h1El && h1El.innerText.trim()) ||
            (document.querySelector('meta[property="og:title"]')?.content) ||
            document.title || '';

          const ogImage = document.querySelector('meta[property="og:image"]')?.content || '';
          const authorMeta = document.querySelector('meta[name="author"]')?.content ||
            document.querySelector('[rel="author"], .author-name, .byline')?.innerText?.trim() || '';
          const timeEl = document.querySelector('time[datetime], meta[property="article:published_time"]');
          const dateText = timeEl ? (timeEl.getAttribute('content') || timeEl.innerText || timeEl.getAttribute('datetime') || '') : '';

          // Deep clone article content and sanitize ads/junk while preserving ALL images & videos
          const clone = sourceNode.cloneNode(true);

          // Remove duplicate H1 inside cloned body if we render headline at top
          const cloneH1 = clone.querySelector('h1');
          if (cloneH1 && headline && cloneH1.innerText.trim().toLowerCase() === headline.toLowerCase()) {
            cloneH1.remove();
          }

          // Strip non-content noise inside article
          const junkSelectors = [
            'script', 'style', 'noscript', 'form', 'aside', 'nav', 'footer', 'button:not([class*="play"])',
            '.ad', '.ads', '.advert', '.advertisement', '.adsbygoogle', '[id*="ad-"]', '[class*="ad-"]',
            '[class*="sponsor"]', '[class*="promo"]', '[class*="newsletter"]', '[class*="subscribe"]',
            '[class*="share"]', '[class*="social"]', '[class*="related"]', '[class*="recommended"]',
            '[class*="read-more"]', '[class*="comment"]', '[class*="sidebar"]', '[class*="widget"]',
            '[class*="author-bio"]', '[class*="cookie"]', '[class*="popup"]', '[class*="modal"]',
            '[data-ad]', '[data-ad-slot]', '[aria-label*="advertisement" i]'
          ];
          junkSelectors.forEach(sel => {
            try {
              clone.querySelectorAll(sel).forEach(el => {
                // Never strip a container that holds a real video or YouTube/Vimeo iframe
                if (el.querySelector && el.querySelector('video, iframe[src*="youtube"], iframe[src*="youtu.be"], iframe[src*="vimeo"], iframe[src*="jwplayer"], iframe[src*="mux"]')) {
                  return;
                }
                el.remove();
              });
            } catch(e) {}
          });

          // Hydrate lazy-loaded images (data-src, data-lazy-src, data-original, srcset)
          clone.querySelectorAll('img').forEach(img => {
            const realSrc = img.getAttribute('data-src') || img.getAttribute('data-lazy-src') ||
              img.getAttribute('data-original') || img.getAttribute('data-url') || img.getAttribute('src');
            if (realSrc && !realSrc.startsWith('data:image/svg') && !realSrc.startsWith('data:image/gif')) {
              img.setAttribute('src', realSrc);
            }
            const realSrcset = img.getAttribute('data-srcset') || img.getAttribute('data-lazy-srcset');
            if (realSrcset) img.setAttribute('srcset', realSrcset);
            img.removeAttribute('loading');
            img.removeAttribute('width');
            img.removeAttribute('height');
            img.style.cssText = '';

            // Drop tiny tracking pixels / avatar icons
            const srcLower = (img.getAttribute('src') || '').toLowerCase();
            if (!srcLower || srcLower.includes('1x1') || srcLower.includes('pixel') || srcLower.includes('doubleclick') || srcLower.includes('gravatar')) {
              img.remove();
            }
          });

          // Preserve real video embeds (YouTube, Vimeo, Wistia, Brightcove, Streamable, MP4) & drop ad iframes
          clone.querySelectorAll('iframe').forEach(frame => {
            const src = (frame.getAttribute('src') || frame.getAttribute('data-src') || '').toLowerCase();
            const isVideo = src.includes('youtube') || src.includes('youtu.be') || src.includes('vimeo') ||
              src.includes('dailymotion') || src.includes('wistia') || src.includes('loom') ||
              src.includes('streamable') || src.includes('vidyard') || src.includes('jwplatform') ||
              src.includes('cloudflarestream') || src.includes('mux') || src.includes('tiktok') ||
              src.includes('instagram.com') || src.includes('player.');
            if (!isVideo) {
              frame.remove();
            } else {
              if (!frame.getAttribute('src') && frame.getAttribute('data-src')) {
                frame.setAttribute('src', frame.getAttribute('data-src'));
              }
              frame.setAttribute('allowfullscreen', 'true');
              frame.classList.add('__scoop_video_frame');
              frame.style.cssText = '';
            }
          });

          // Ensure native HTML5 <video> elements have controls & crisp sizing
          clone.querySelectorAll('video').forEach(vid => {
            vid.setAttribute('controls', 'true');
            vid.setAttribute('playsinline', 'true');
            vid.style.cssText = '';
          });

          // Strip inline styles that break clean typography
          clone.querySelectorAll('p, div, span, section, figure, figcaption, h2, h3, h4, ul, ol, li, blockquote').forEach(el => {
            el.removeAttribute('style');
          });

          // Check if hero og:image is already inside cloned article
          let includeHero = false;
          if (ogImage) {
            const existingImgs = Array.from(clone.querySelectorAll('img')).map(i => i.getAttribute('src') || '');
            const baseOG = ogImage.split('?')[0].split('/').pop() || '';
            const alreadyPresent = existingImgs.some(s => s && baseOG && s.includes(baseOG));
            if (!alreadyPresent) includeHero = true;
          }

          // Clean previous reader if re-applying (e.g., theme switch)
          const oldRoot = document.getElementById('__scoop_reader_root');
          if (oldRoot) oldRoot.remove();
          const oldStyle = document.getElementById('__scoop_reader_style');
          if (oldStyle) oldStyle.remove();

          // Load Google Sans Flex (Gemini body) + Geist (minimal headings) in Clean Focus Reader
          if (!document.getElementById('__scoop_reader_fonts')) {
            const fl = document.createElement('link');
            fl.id = '__scoop_reader_fonts';
            fl.rel = 'stylesheet';
            fl.href = 'https://fonts.googleapis.com/css2?family=Google+Sans+Flex:opsz,wght@8..144,400..700&family=Geist:wght@500..700&display=swap';
            document.head.appendChild(fl);
          }

          const style = document.createElement('style');
          style.id = '__scoop_reader_style';
          style.textContent = `
            #__scoop_reader_root {
              position: fixed !important;
              inset: 0 !important;
              z-index: 2147483646 !important;
              overflow-y: auto !important;
              overflow-x: hidden !important;
              background: ${IS_DARK ? '#0E0E13' : '#F7F7F4'} !important;
              color: ${IS_DARK ? '#F3F3F7' : '#141418'} !important;
              font-family: "Google Sans Flex", "Google Sans Text", "Google Sans", -apple-system, BlinkMacSystemFont, system-ui, sans-serif !important;
              -webkit-font-smoothing: antialiased !important;
              line-height: 1.72 !important;
              padding: 40px 28px 88px !important;
              box-sizing: border-box !important;
            }
            #__scoop_reader_root * {
              box-sizing: border-box !important;
              max-width: 100% !important;
            }
            .__scoop_article_wrap {
              max-width: 780px !important;
              margin: 0 auto !important;
              background: ${IS_DARK ? 'rgba(24,24,32,0.88)' : '#FFFFFF'} !important;
              border: 1px solid ${IS_DARK ? 'rgba(255,255,255,0.10)' : 'rgba(17,17,20,0.08)'} !important;
              border-radius: 26px !important;
              padding: 42px 48px 54px !important;
              box-shadow: ${IS_DARK ? '0 24px 64px rgba(0,0,0,0.5)' : '0 20px 54px rgba(17,17,24,0.07)'} !important;
            }
            .__scoop_meta_bar {
              display: flex !important;
              align-items: center !important;
              flex-wrap: wrap !important;
              gap: 10px !important;
              margin-bottom: 16px !important;
              font-size: 12px !important;
              font-weight: 700 !important;
              letter-spacing: 0.05em !important;
              text-transform: uppercase !important;
              color: ${IS_DARK ? '#9C9CAE' : '#6B6B76'} !important;
            }
            .__scoop_clean_pill {
              display: inline-flex !important;
              align-items: center !important;
              gap: 6px !important;
              padding: 4px 11px !important;
              border-radius: 999px !important;
              background: #FA681E !important;
              color: #FFFFFF !important;
              font-size: 10.5px !important;
              font-weight: 800 !important;
            }
            .__scoop_h1 {
              font-family: "Geist", "Google Sans Flex", -apple-system, BlinkMacSystemFont, sans-serif !important;
              font-size: clamp(26px, 3.4vw, 38px) !important;
              font-weight: 640 !important;
              letter-spacing: -0.036em !important;
              line-height: 1.16 !important;
              margin: 0 0 18px 0 !important;
              color: ${IS_DARK ? '#FFFFFF' : '#111114'} !important;
            }
            .__scoop_hero {
              width: 100% !important;
              max-height: 460px !important;
              object-fit: cover !important;
              border-radius: 18px !important;
              margin: 8px 0 28px !important;
              display: block !important;
              border: 1px solid ${IS_DARK ? 'rgba(255,255,255,0.1)' : 'rgba(0,0,0,0.08)'} !important;
            }
            .__scoop_body {
              font-size: 16.5px !important;
              line-height: 1.76 !important;
              color: ${IS_DARK ? '#DCDCE5' : '#26262C'} !important;
            }
            .__scoop_body p {
              margin: 0 0 18px 0 !important;
            }
            .__scoop_body h2, .__scoop_body h3, .__scoop_body h4 {
              font-family: "Geist", "Google Sans Flex", -apple-system, BlinkMacSystemFont, sans-serif !important;
              font-weight: 620 !important;
              letter-spacing: -0.025em !important;
              line-height: 1.25 !important;
              color: ${IS_DARK ? '#FFFFFF' : '#111114'} !important;
              margin: 30px 0 12px 0 !important;
            }
            .__scoop_body h2 { font-size: 24px !important; }
            .__scoop_body h3 { font-size: 19px !important; }
            .__scoop_body a {
              color: #FA681E !important;
              text-decoration: underline !important;
              text-underline-offset: 3px !important;
            }
            .__scoop_body img, .__scoop_body picture img {
              width: 100% !important;
              height: auto !important;
              border-radius: 16px !important;
              margin: 22px 0 !important;
              display: block !important;
              box-shadow: 0 10px 30px rgba(0,0,0,0.14) !important;
            }
            .__scoop_body figure {
              margin: 24px 0 !important;
            }
            .__scoop_body figcaption {
              font-size: 12.5px !important;
              color: ${IS_DARK ? '#9C9CAE' : '#6B6B76'} !important;
              margin-top: 8px !important;
              text-align: center !important;
            }
            .__scoop_body video {
              width: 100% !important;
              max-height: 520px !important;
              border-radius: 16px !important;
              margin: 24px 0 !important;
              background: #000 !important;
              display: block !important;
            }
            .__scoop_body .__scoop_video_frame {
              width: 100% !important;
              aspect-ratio: 16 / 9 !important;
              height: auto !important;
              min-height: 360px !important;
              border: none !important;
              border-radius: 16px !important;
              margin: 24px 0 !important;
              display: block !important;
              background: #000 !important;
            }
            .__scoop_body blockquote {
              margin: 22px 0 !important;
              padding: 14px 20px !important;
              border-left: 4px solid #8D6FF7 !important;
              background: ${IS_DARK ? 'rgba(141,111,247,0.12)' : 'rgba(141,111,247,0.08)'} !important;
              border-radius: 0 14px 14px 0 !important;
              font-style: italic !important;
            }
            .__scoop_body pre, .__scoop_body code {
              font-family: ui-monospace, "SF Mono", Menlo, monospace !important;
              background: ${IS_DARK ? 'rgba(255,255,255,0.08)' : 'rgba(17,17,20,0.06)'} !important;
              border-radius: 8px !important;
            }
            .__scoop_body code { padding: 2px 6px !important; font-size: 14px !important; }
            .__scoop_body pre { padding: 16px 18px !important; overflow-x: auto !important; margin: 20px 0 !important; }
            .__scoop_body ul, .__scoop_body ol {
              margin: 0 0 18px 22px !important;
            }
            .__scoop_body li { margin-bottom: 8px !important; }
            @media (max-width: 760px) {
              .__scoop_article_wrap { padding: 26px 22px 36px !important; }
            }
          `;
          document.head.appendChild(style);

          const root = document.createElement('div');
          root.id = '__scoop_reader_root';

          const wrap = document.createElement('article');
          wrap.className = '__scoop_article_wrap';

          const meta = document.createElement('div');
          meta.className = '__scoop_meta_bar';
          const cleanDomain = HOST.replace(/^www\\./, '');
          const cleanDate = dateText ? dateText.slice(0, 16) : '';
          meta.innerHTML = `<span class="__scoop_clean_pill">✦ CLEAN FOCUS</span><span>${cleanDomain}</span>` +
            (authorMeta ? `<span>· ${authorMeta.replace(/</g, '&lt;').slice(0, 60)}</span>` : '') +
            (cleanDate ? `<span>· ${cleanDate.replace(/</g, '&lt;')}</span>` : '');
          wrap.appendChild(meta);

          if (headline) {
            const h1 = document.createElement('h1');
            h1.className = '__scoop_h1';
            h1.textContent = headline;
            wrap.appendChild(h1);
          }

          if (includeHero && ogImage) {
            const hero = document.createElement('img');
            hero.className = '__scoop_hero';
            hero.src = ogImage;
            hero.onerror = () => hero.remove();
            wrap.appendChild(hero);
          }

          const bodyWrap = document.createElement('div');
          bodyWrap.className = '__scoop_body';
          bodyWrap.appendChild(clone);
          wrap.appendChild(bodyWrap);

          root.appendChild(wrap);
          document.documentElement.appendChild(root);
          document.documentElement.style.overflow = 'hidden';
          if (document.body) document.body.style.overflow = 'hidden';

          return { applied: true, eligible: true };
        })();
        """
    }
}
