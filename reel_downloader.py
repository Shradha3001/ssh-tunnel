#!/usr/bin/env python3
"""
Instagram Reel Downloader with SOCKS5 Proxy Support
Routes traffic through SSH tunnel to Windows PC residential IP
"""

import requests
import random
import time
import csv
import os
import sys
from zipfile import ZipFile
import logging
from pathlib import Path

# Set up logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('download.log'),
        logging.StreamHandler(sys.stdout)
    ]
)

# User agents list
USER_AGENTS = [
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:121.0) Gecko/20100101 Firefox/121.0',
    'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
    'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.1 Safari/605.1.15',
    'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
]

PROXY_PORT = 1080
PROXY_URL = f'socks5://127.0.0.1:{PROXY_PORT}'


def get_proxied_session(use_proxy=True):
    """
    Create a requests session with proxy support
    
    Args:
        use_proxy: If False, creates session without proxy (fallback mode)
    
    Returns:
        requests.Session object configured with proxy
    """
    session = requests.Session()
    
    # Set realistic headers
    headers = {
        'User-Agent': random.choice(USER_AGENTS),
        'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,image/apng,*/*;q=0.8',
        'Accept-Language': 'en-US,en;q=0.9',
        'Accept-Encoding': 'gzip, deflate, br',
        'Connection': 'keep-alive',
        'Upgrade-Insecure-Requests': '1',
        'Sec-Fetch-Dest': 'document',
        'Sec-Fetch-Mode': 'navigate',
        'Sec-Fetch-Site': 'none',
        'Sec-Fetch-User': '?1',
        'Cache-Control': 'max-age=0',
        'Referer': 'https://www.google.com/'
    }
    session.headers.update(headers)
    
    # Configure proxy if enabled
    if use_proxy:
        proxies = {
            'http': PROXY_URL,
            'https': PROXY_URL
        }
        session.proxies.update(proxies)
        logging.info("Session configured with SOCKS5 proxy")
    else:
        logging.warning("Session configured WITHOUT proxy (direct connection)")
    
    return session


def verify_proxy_connection(session):
    """
    Test if proxy is working correctly
    
    Args:
        session: requests.Session object
    
    Returns:
        tuple: (success: bool, ip: str or None)
    """
    try:
        response = session.get('https://httpbin.org/ip', timeout=10)
        ip_info = response.json()
        ip = ip_info.get('origin', 'Unknown')
        logging.info(f"Current IP via proxy: {ip}")
        return True, ip
    except requests.exceptions.ProxyError as e:
        logging.error(f"Proxy error: {e}")
        return False, None
    except Exception as e:
        logging.error(f"Connection test failed: {e}")
        return False, None


def download_reel(session, url, output_dir):
    """
    Download a single Instagram reel
    Replace this with your actual SnapInsta.to scraping logic
    
    Args:
        session: requests.Session object with proxy configured
        url: Instagram reel URL
        output_dir: Directory to save the video
    
    Returns:
        str: Path to downloaded file, or None if failed
    """
    try:
        logging.info(f"Downloading: {url}")
        
        # TODO: Implement your actual download logic here
        # This is a placeholder - you'll need to:
        # 1. Extract reel ID from URL
        # 2. Call SnapInsta.to API or scrape their page
        # 3. Get direct video URL
        # 4. Download the video file
        
        # Example placeholder:
        # response = session.get(f"https://snapinsta.to/api/download?url={url}", timeout=30)
        # video_url = extract_video_url(response.text)
        # video_response = session.get(video_url, stream=True)
        # filename = f"{output_dir}/reel_{int(time.time())}.mp4"
        # with open(filename, 'wb') as f:
        #     for chunk in video_response.iter_content(chunk_size=8192):
        #         f.write(chunk)
        
        # For now, return a placeholder
        logging.warning("download_reel() is not implemented yet - add your scraping logic")
        return None
        
    except requests.exceptions.ProxyError:
        logging.error(f"Proxy error for {url} - tunnel may be down")
        return None
    except requests.exceptions.Timeout:
        logging.error(f"Timeout for {url}")
        return None
    except Exception as e:
        logging.error(f"Error downloading {url}: {e}")
        return None


def bulk_download(csv_file, output_dir='downloads', use_proxy=True, retry_without_proxy=True):
    """
    Download multiple reels from CSV file
    
    Args:
        csv_file: Path to CSV with URLs (one per line)
        output_dir: Directory to save downloads
        use_proxy: Whether to use SOCKS proxy (default True)
        retry_without_proxy: If True, fallback to direct connection on proxy failure
    """
    os.makedirs(output_dir, exist_ok=True)
    downloaded_files = []
    failed_count = 0
    
    # Create session
    session = get_proxied_session(use_proxy=use_proxy)
    
    # Verify proxy if enabled
    if use_proxy:
        success, ip = verify_proxy_connection(session)
        if not success:
            logging.error("Proxy not working! Check if tunnel is active.")
            if retry_without_proxy:
                response = input("Continue without proxy? (yes/no): ").strip().lower()
                if response == 'yes':
                    session = get_proxied_session(use_proxy=False)
                    logging.warning("Switched to direct connection mode")
                else:
                    logging.error("Aborting download")
                    return
            else:
                logging.error("Aborting download - proxy required")
                return
        else:
            logging.info(f"✓ Proxy verified! Using IP: {ip}")
    
    # Read URLs from CSV
    try:
        with open(csv_file, 'r', encoding='utf-8') as f:
            reader = csv.reader(f)
            urls = [row[0].strip() for row in reader if row and row[0].strip() and not row[0].strip().startswith('#')]
    except FileNotFoundError:
        logging.error(f"CSV file not found: {csv_file}")
        return
    except Exception as e:
        logging.error(f"Error reading CSV: {e}")
        return
    
    logging.info(f"Found {len(urls)} URLs to process")
    
    # Download each URL
    for i, url in enumerate(urls, 1):
        logging.info(f"\n{'='*60}")
        logging.info(f"Processing {i}/{len(urls)}: {url}")
        logging.info(f"{'='*60}")
        
        filepath = download_reel(session, url, output_dir)
        if filepath:
            downloaded_files.append(filepath)
            failed_count = 0  # Reset failure counter on success
        else:
            failed_count += 1
            logging.warning(f"Failed to download: {url}")
            
            # Switch to direct connection after 3 failures
            if failed_count >= 3 and use_proxy and retry_without_proxy:
                logging.warning("Multiple failures detected. Switching to direct connection...")
                session = get_proxied_session(use_proxy=False)
                failed_count = 0
        
        # Human-like delay between requests
        if i < len(urls):
            delay = random.uniform(5, 15)
            logging.info(f"Waiting {delay:.1f}s before next download...")
            time.sleep(delay)
    
    # Create ZIP file
    if downloaded_files:
        zip_path = f"{output_dir}.zip"
        logging.info(f"\nCreating ZIP archive: {zip_path}")
        try:
            with ZipFile(zip_path, 'w') as zipf:
                for file in downloaded_files:
                    if os.path.exists(file):
                        zipf.write(file, os.path.basename(file))
            logging.info(f"✓ Created ZIP: {zip_path}")
            logging.info(f"✓ Successfully downloaded {len(downloaded_files)}/{len(urls)} videos")
        except Exception as e:
            logging.error(f"Error creating ZIP: {e}")
    else:
        logging.warning("No files were downloaded")


def main():
    """Main entry point"""
    print("="*60)
    print("Instagram Reel Downloader with SOCKS5 Proxy")
    print("="*60)
    print()
    
    # Test proxy connection first
    print("Testing proxy connection...")
    test_session = get_proxied_session(use_proxy=True)
    success, ip = verify_proxy_connection(test_session)
    
    if success:
        print(f"✓ Proxy is working! Using IP: {ip}")
        print()
        
        # Get CSV file path
        csv_file = input("Enter CSV file path with URLs: ").strip()
        if not csv_file:
            logging.error("No CSV file provided")
            return
        
        if not os.path.exists(csv_file):
            logging.error(f"CSV file not found: {csv_file}")
            return
        
        # Run bulk download
        bulk_download(csv_file, use_proxy=True)
    else:
        print("✗ Proxy connection failed")
        print("Make sure SSH tunnel is running on EC2:")
        print("  ./tunnel.sh")
        print()
        response = input("Continue without proxy? (yes/no): ").strip().lower()
        if response == 'yes':
            csv_file = input("Enter CSV file path with URLs: ").strip()
            if csv_file and os.path.exists(csv_file):
                bulk_download(csv_file, use_proxy=False)
        else:
            print("Aborting. Please start the SSH tunnel first.")


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        print("\n\nDownload interrupted by user")
        sys.exit(0)
    except Exception as e:
        logging.error(f"Fatal error: {e}", exc_info=True)
        sys.exit(1)

