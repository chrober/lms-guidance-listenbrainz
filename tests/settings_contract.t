use strict;
use warnings;
use Test::More;
use lib '.';
{
    package LocalPrefs;
    sub new { bless {values => {}}, shift }
    sub init { my ($self, $defaults) = @_; $self->{values}{$_} = $defaults->{$_} for grep { !exists $self->{values}{$_} } keys %$defaults }
    sub get { $_[0]{values}{$_[1]} }
    sub set { $_[0]{values}{$_[1]} = $_[2] }
    package Slim::Utils::Prefs;
    our $PREFS = LocalPrefs->new;
    sub preferences { $PREFS }
    $INC{'Slim/Utils/Prefs.pm'} = __FILE__;
    package Slim::Web::Settings;
    sub handler { $_[2] }
    $INC{'Slim/Web/Settings.pm'} = __FILE__;
    package Plugins::ListenBrainzGuidance::GraphJobs;
    sub status { { progress => {} } }
    sub graph_status { {} }
    $INC{'Plugins/ListenBrainzGuidance/GraphJobs.pm'} = __FILE__;
}
require 'ListenBrainzGuidance/Provider.pm';
$INC{'Plugins/ListenBrainzGuidance/Provider.pm'} = __FILE__;
require 'ListenBrainzGuidance/PersistenceLog.pm';
$INC{'Plugins/ListenBrainzGuidance/PersistenceLog.pm'} = __FILE__;
require 'ListenBrainzGuidance/Settings.pm';
{
    no warnings 'redefine';
    my $original = \&Plugins::ListenBrainzGuidance::Provider::guidance_provider_descriptor_v1;
    local *Plugins::ListenBrainzGuidance::Provider::guidance_provider_descriptor_v1 = sub {
        my $descriptor = $original->();
        push @{$descriptor->{controls}}, {key=>'future_influence',type=>'integer',minimum=>-10,maximum=>10,
            factory_default=>0,host_overridable=>1,render_as=>'number',label_token=>'FUTURE_LABEL',help_token=>'FUTURE_HELP'};
        push @{$descriptor->{controls}}, {key=>'future_flag',type=>'boolean',factory_default=>1,
            host_overridable=>1,label_token=>'FLAG_LABEL',help_token=>'FLAG_HELP'};
        return $descriptor;
    };
    my $params = {};
    Plugins::ListenBrainzGuidance::Settings->beforeRender($params);
    my ($future) = grep { ($_->{key} || '') eq 'future_influence' } @{$params->{provider_guidance_controls} || []};
    is($future && $future->{label_token}, 'FUTURE_LABEL', 'a new declared guidance control appears on the provider page');
    is($future && $future->{render_as}, 'number', 'the provider page preserves the declared control style');
    Plugins::ListenBrainzGuidance::Settings->handler(undef, {saveSettings=>1,pref_future_influence=>-7});
    is($Slim::Utils::Prefs::PREFS->get('future_influence'), -7, 'a new signed control saves without a hard-coded key list');
    $Slim::Utils::Prefs::PREFS->set('future_flag', 1);
    Plugins::ListenBrainzGuidance::Settings->handler(undef, {saveSettings=>1,pref_future_influence=>0});
    is($Slim::Utils::Prefs::PREFS->get('future_flag'), 0, 'an unchecked declared checkbox is saved as false');
}
my $page = 'ListenBrainzGuidance/HTML/EN/plugins/ListenBrainzGuidance/settings/listenbrainzguidance.html';
open my $fh, '<', $page or die $!;
my $html = do { local $/; <$fh> };
like($html, qr/settings\/footer\.html/, 'settings have an explicit Save button');
my $controls = Plugins::ListenBrainzGuidance::Settings::_guidance_controls(
    Plugins::ListenBrainzGuidance::Provider::guidance_provider_descriptor_v1(), {});
ok((grep { $_->{key} eq 'listenbrainz_track_influence' } @$controls), 'recording influence is configurable');
ok((grep { $_->{key} eq 'listenbrainz_artist_mode' } @$controls), 'artist strategy is configurable');
like($html, qr/pref_retrieval_policy/, 'offline retrieval policy is configurable');
like($html, qr/pref_storage_scope/, 'offline storage scope is configurable');
unlike($html, qr/pref_api_key|pref_source/, 'Last.fm credentials and source are not exposed');
Plugins::ListenBrainzGuidance::Settings->handler(undef, {
    saveSettings => 1, pref_listenbrainz_track_influence => 0,
    pref_listenbrainz_artist_level => 80, pref_listenbrainz_artist_mode => 'bounded_influence',
    pref_artist_result_limit => '',
});
is($Slim::Utils::Prefs::PREFS->get('listenbrainz_track_influence'), 0, 'zero influence is preserved');
is($Slim::Utils::Prefs::PREFS->get('listenbrainz_artist_level'), 80, 'artist strength is saved');
is($Slim::Utils::Prefs::PREFS->get('listenbrainz_artist_mode'), 'bounded_influence', 'artist mode is saved');
is($Slim::Utils::Prefs::PREFS->get('artist_result_limit'), 0, 'empty limit represents unlimited');
done_testing();
