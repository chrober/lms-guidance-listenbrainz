use strict;
use warnings;
use Test::More;

BEGIN {
    eval { require Template; 1 } or plan skip_all => 'Template Toolkit is required';
    package LocalPrefs;
    sub get { return undef }
    package Slim::Utils::Prefs;
    sub preferences { bless {}, 'LocalPrefs' }
    $INC{'Slim/Utils/Prefs.pm'} = __FILE__;
    package Slim::Web::Settings;
    sub handler { return 1 }
    $INC{'Slim/Web/Settings.pm'} = __FILE__;
}

use lib '.';
require 'ListenBrainzGuidance/Provider.pm';
$INC{'Plugins/ListenBrainzGuidance/Provider.pm'} = $INC{'ListenBrainzGuidance/Provider.pm'};
require 'ListenBrainzGuidance/PersistenceLog.pm';
$INC{'Plugins/ListenBrainzGuidance/PersistenceLog.pm'} = $INC{'ListenBrainzGuidance/PersistenceLog.pm'};
require 'ListenBrainzGuidance/Settings.pm';

my $controls = Plugins::ListenBrainzGuidance::Settings::_guidance_controls({controls=>[
    {key=>'novel', type=>'integer', minimum=>-10, maximum=>10, factory_default=>0,
        host_overridable=>1, render_as=>'slider', label_token=>'NOVEL_LABEL', help_token=>'NOVEL_HELP'},
    {key=>'horizon', type=>'integer', minimum=>1, maximum=>365, factory_default=>30,
        host_overridable=>1, render_as=>'number', label_token=>'HORIZON_LABEL', help_token=>'HORIZON_HELP'},
    {key=>'mode', type=>'enum', values=>[qw(a b)], option_labels=>{a=>'OPTION_A',b=>'OPTION_B'},
        host_overridable=>1, factory_default=>'a', label_token=>'MODE_LABEL', help_token=>'MODE_HELP'},
]}, {novel=>-7, mode=>'b'});
open my $fh, '<', 'ListenBrainzGuidance/HTML/EN/plugins/ListenBrainzGuidance/settings/listenbrainzguidance.html' or die $!;
my $source = do { local $/; <$fh> };
$source =~ s/\[% PROCESS settings\/(?:header|footer)\.html %\]//g;
my $wrappers = <<'TT';
[% BLOCK settingSection %]<section>[% content %]</section>[% END %]
[% BLOCK settingGroup %]<div class="control">[% title %][% content %]</div>[% END %]
TT
my $template = Template->new({FILTERS=>{string=>sub { $_[0] }}}) or die Template->error;
my $html = '';
ok($template->process(\($wrappers . $source), {provider_guidance_controls=>$controls,
    provider_status=>{available=>1},prefs=>{}}, \$html), 'ListenBrainz settings render') or diag $template->error;
like($html, qr/NOVEL_LABEL.*sliderInput_-10_10_1[^\"]*"\s+name="pref_novel"[^>]*value="-7"/s,
    'a newly declared slider and its saved value appear in the rendered page');
like($html, qr/HORIZON_LABEL.*class="stdedit"\s+name="pref_horizon"/s,
    'a declared numeric field renders without slider styling');
like($html, qr/<option value="b"\s+selected[^>]*>OPTION_B<\/option>/,
    'declared enum options are localized and selected');
my $real_controls = Plugins::ListenBrainzGuidance::Settings::_guidance_controls(
    Plugins::ListenBrainzGuidance::Provider::guidance_provider_descriptor_v1(),
    {listenbrainz_track_influence=>33, listenbrainz_artist_mode=>'bounded_influence', listenbrainz_artist_level=>77});
$html = '';
ok($template->process(\($wrappers . $source), {provider_guidance_controls=>$real_controls,
    provider_status=>{available=>1},prefs=>{}}, \$html), 'the real ListenBrainz descriptor renders');
like($html, qr/id="listenbrainz-guidance-defaults".*name="pref_listenbrainz_track_influence"[^>]*value="33".*name="pref_listenbrainz_artist_mode".*<option value="bounded_influence"\s+selected.*name="pref_listenbrainz_artist_level"[^>]*value="77".*id="listenbrainz-guidance-graph-section"/s,
    'existing controls retain their order, selected values and section');
unlike($html, qr/name="pref_(?:source|api_key_source|api_key)"/,
    'the real descriptor does not render Last.fm source or credential controls');
done_testing;
