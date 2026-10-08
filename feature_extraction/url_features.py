import re
import ipaddress
from urllib.parse import urlparse

TRUSTED_DOMAINS = {
    # Big tech, search & OS
    "apple.com",
    "google.com",
    "microsoft.com",
    "yahoo.com",
    "bing.com",
    "github.com",
    "gitlab.com",
    "wikipedia.org",
    "adobe.com",
    "openai.com",
    "cloudflare.com",

    # Social media & messaging
    "facebook.com",
    "instagram.com",
    "threads.net",
    "linkedin.com",
    "twitter.com",
    "x.com",
    "reddit.com",
    "tiktok.com",
    "snapchat.com",
    "pinterest.com",
    "tumblr.com",
    "whatsapp.com",
    "telegram.org",
    "discord.com",
    "signal.org",

    # Gaming & entertainment
    "roblox.com",
    "steampowered.com",
    "steamcommunity.com",
    "epicgames.com",
    "riotgames.com",
    "playstation.com",
    "xbox.com",
    "nintendo.com",
    "ea.com",
    "blizzard.com",
    "minecraft.net",
    "twitch.tv",
    "youtube.com",
    "netflix.com",
    "spotify.com",
    "disneyplus.com",
    "hulu.com",

    # E-commerce & shopping
    "amazon.com",
    "ebay.com",
    "shopify.com",
    "walmart.com",
    "target.com",
    "aliexpress.com",
    "alibaba.com",
    "shopee.com",
    "shopee.com.my",
    "lazada.com",
    "lazada.com.my",

    # Finance, banking & payments
    "paypal.com",
    "stripe.com",
    "visa.com",
    "mastercard.com",
    "americanexpress.com",
    "maybank2u.com.my",
    "cimbclicks.com.my",
    "rhbgroup.com",
    "publicbank.com.my",
    "touchngo.com.my",

    # Productivity, work & communication
    "zoom.us",
    "slack.com",
    "dropbox.com",
    "notion.so",
    "canva.com",
    "figma.com",
    "medium.com",
    "quora.com",
    "stackoverflow.com",

    # Cloud & email delivery infra
    "amazonaws.com",
    "googleusercontent.com",
    "sendgrid.net",
    "mailchimp.com",
}


def is_trusted_domain(url):
    """Return True for a trusted domain or one of its subdomains."""
    parsed_url = urlparse(url if "://" in url else f"//{url}")
    domain = parsed_url.netloc.lower().split("@")[-1].split(":")[0].rstrip(".")
    domain = domain.removeprefix("www.")
    return any(
        domain == trusted or domain.endswith(f".{trusted}")
        for trusted in TRUSTED_DOMAINS
    )


def extract_url_features(url):

    # Add scheme if missing
    if "://" not in url:
        url = "http://" + url

    parsed_url = urlparse(url)

    # Get domain
    domain = parsed_url.netloc.split("@")[-1].split(":")[0]

    # -------------------------
    # URLLength
    # -------------------------
    url_length = len(url)

    # -------------------------
    # DomainLength
    # -------------------------
    domain_length = len(domain)

    # -------------------------
    # IsDomainIP
    # -------------------------
    try:
        ipaddress.ip_address(domain)
        is_domain_ip = 1
    except ValueError:
        is_domain_ip = 0

    # -------------------------
    # TLDLength
    # Example: .com = 3
    # -------------------------
    domain_parts = domain.split(".")
    tld = domain_parts[-1] if len(domain_parts) > 1 else ""
    tld_length = len(tld)

    # -------------------------
    # NoOfSubDomain
    # -------------------------
    no_of_subdomain = max(0, len(domain_parts) - 2)

    # -------------------------
    # Obfuscation
    # Example: %20
    # -------------------------
    obfuscated_chars = re.findall(r"%[0-9a-fA-F]{2}", url)

    no_of_obfuscated_char = len(obfuscated_chars)

    has_obfuscation = (
        1 if no_of_obfuscated_char > 0 else 0
    )

    obfuscation_ratio = (
        no_of_obfuscated_char / url_length
        if url_length > 0 else 0
    )

    # -------------------------
    # Letters
    # -------------------------
    no_of_letters = sum(
        char.isalpha() for char in url
    )

    letter_ratio = (
        no_of_letters / url_length
        if url_length > 0 else 0
    )

    # -------------------------
    # Digits
    # -------------------------
    no_of_digits = sum(
        char.isdigit() for char in url
    )

    digit_ratio = (
        no_of_digits / url_length
        if url_length > 0 else 0
    )

    # -------------------------
    # Special characters
    # -------------------------
    no_of_equals = url.count("=")

    no_of_qmark = url.count("?")

    no_of_ampersand = url.count("&")

    special_chars = re.findall(
        r"[^a-zA-Z0-9]",
        url
    )

    no_of_other_special_chars = len(
        [
            char for char in special_chars
            if char not in [
                ":",
                "/",
                ".",
                "=",
                "?",
                "&"
            ]
        ]
    )

    special_char_ratio = (
        len(special_chars) / url_length
        if url_length > 0 else 0
    )

    # -------------------------
    # IsHTTPS
    # -------------------------
    is_https = (
        1 if parsed_url.scheme == "https"
        else 0
    )

    # IMPORTANT:
    # Order MUST match model training
    features = [
        url_length,
        domain_length,
        is_domain_ip,
        tld_length,
        no_of_subdomain,
        has_obfuscation,
        no_of_obfuscated_char,
        obfuscation_ratio,
        no_of_letters,
        letter_ratio,
        no_of_digits,
        digit_ratio,
        no_of_equals,
        no_of_qmark,
        no_of_ampersand,
        no_of_other_special_chars,
        special_char_ratio,
        is_https
    ]

    return features