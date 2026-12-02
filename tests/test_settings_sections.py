import unittest
from html.parser import HTMLParser
from pathlib import Path


class SettingsSections(HTMLParser):
    def __init__(self):
        super().__init__()
        self.stack = []
        self.fields = {}

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag == 'div':
            self.stack.append(attrs.get('id'))
        if attrs.get('name', '').startswith('pref_'):
            self.fields[attrs['name']] = tuple(self.stack)

    def handle_endtag(self, tag):
        if tag == 'div' and self.stack:
            self.stack.pop()


class SettingsSectionTest(unittest.TestCase):
    def test_listenbrainz_requires_no_lastfm_source_or_api_key_controls(self):
        path = Path('ListenBrainzGuidance/HTML/EN/plugins/ListenBrainzGuidance/settings/listenbrainzguidance.html')
        sections = SettingsSections()
        sections.feed(path.read_text(encoding='utf-8'))
        for field in ('pref_source', 'pref_api_key_source', 'pref_api_key'):
            self.assertNotIn(field, sections.fields)
        for field in ('pref_listenbrainz_track_influence', 'pref_listenbrainz_artist_mode', 'pref_listenbrainz_artist_level'):
            self.assertIn('listenbrainz-guidance-defaults', sections.fields[field])
            self.assertNotIn('listenbrainz-guidance-connection', sections.fields[field])


if __name__ == '__main__':
    unittest.main()
