package Plugins::ListenBrainzGuidance::Settings;

use strict;
use warnings;
use base qw(Slim::Web::Settings);
use Slim::Utils::Prefs;
use Plugins::ListenBrainzGuidance::Provider;
use Plugins::ListenBrainzGuidance::PersistenceLog;
use File::Spec::Functions qw(catfile);

my $prefs = Slim::Utils::Prefs::preferences('plugin.guidancelistenbrainz');
my @PROVIDER_PREFS = qw(retrieval_policy storage_scope artist_result_limit data_budget_mb artist_refresh_days empty_artist_refresh_days);

sub _pref_keys {
    my $descriptor = Plugins::ListenBrainzGuidance::Provider::guidance_provider_descriptor_v1();
    my %seen;
    return grep { defined($_) && !$seen{$_}++ } (
        (map { $_->{key} } grep { ref($_) eq 'HASH' && $_->{key} } @{$descriptor->{controls} || []}),
        @PROVIDER_PREFS,
    );
}

sub name { return 'PLUGIN_LISTENBRAINZGUIDANCE_NAME'; }
sub page { return 'plugins/ListenBrainzGuidance/settings/listenbrainzguidance.html'; }
sub prefs { return ($prefs, _pref_keys()); }

sub beforeRender {
    my ($class, $params) = @_;
    Plugins::ListenBrainzGuidance::Provider::init_preferences();
    $params->{provider_defaults} = Plugins::ListenBrainzGuidance::Provider::guidance_provider_defaults_v1();
    $params->{provider_guidance_controls} = _guidance_controls(
        Plugins::ListenBrainzGuidance::Provider::guidance_provider_descriptor_v1(), $params->{provider_defaults});
    $params->{provider_status} = Plugins::ListenBrainzGuidance::Provider::guidance_provider_status_v1();
    {
        require Plugins::ListenBrainzGuidance::GraphJobs;
        $params->{graph_job} = Plugins::ListenBrainzGuidance::GraphJobs::status();
        $params->{graph_status} = Plugins::ListenBrainzGuidance::GraphJobs::graph_status();
        $params->{graph_status}{database_size} = _format_bytes($params->{graph_status}{database_bytes});
        $params->{graph_status}{retained_lastfm_size} = _format_bytes($params->{graph_status}{retained_lastfm_bytes});
        $params->{graph_status}{budget_full} = _budget_full($params->{graph_status}{retained_lastfm_bytes}, $params->{provider_defaults}{data_budget_mb});
        $params->{graph_status}{budget_rejected_at} = Plugins::ListenBrainzGuidance::PersistenceLog::last_budget_rejection(catfile(Plugins::ListenBrainzGuidance::Provider::_cache_root(), 'persistence-errors'));
        $params->{graph_job}{progress}{retained_lastfm_size} =
            _format_bytes($params->{graph_job}{progress}{retained_lastfm_bytes});
    }
}

sub _guidance_controls {
    my ($descriptor, $defaults) = @_;
    return [map { my $control = $_; +{%$control,
        effective_value => exists($defaults->{$control->{key}}) ? $defaults->{$control->{key}}
            : defined($prefs->get($control->{key})) ? $prefs->get($control->{key}) : $control->{factory_default},
        enum_options => [map { {value=>$_, label_token=>$control->{option_labels}{$_}} }
            @{ref($control->{values}) eq 'ARRAY' ? $control->{values} : []}],
    }} grep { ref($_) eq 'HASH' && $_->{host_overridable} } @{$descriptor->{controls} || []}];
}

sub handler {
    my ($class, $client, $params) = @_;
    Plugins::ListenBrainzGuidance::Provider::init_preferences();
    return $class->SUPER::handler($client, $params) unless $params->{saveSettings};
    my $changed = 0;
    my $descriptor = Plugins::ListenBrainzGuidance::Provider::guidance_provider_descriptor_v1();
    my %controls = map { $_->{key} => $_ } grep { ref($_) eq 'HASH' && $_->{key} } @{$descriptor->{controls} || []};
    for my $key (_pref_keys()) {
        my $param = 'pref_' . $key;
        $params->{$param} = 0 if !exists($params->{$param}) && $controls{$key}
            && $controls{$key}{host_overridable} && ($controls{$key}{type} || '') eq 'boolean';
        next unless exists $params->{$param};
        $changed = 1;
        my $value = $params->{$param};
        if ($key eq 'listenbrainz_artist_mode') {
            $value = Plugins::ListenBrainzGuidance::Provider::_artist_mode($value);
        }
        elsif ($key eq 'retrieval_policy') {
            $value = Plugins::ListenBrainzGuidance::Provider::_retrieval_policy($value);
        }
        elsif ($key eq 'storage_scope') {
            $value = Plugins::ListenBrainzGuidance::Provider::_storage_scope($value);
        }
        elsif ($key eq 'artist_result_limit') {
            $value = !defined($value) || $value eq '' ? 0
                : $value =~ /^\d+$/ && int($value) > 0 ? int($value) : 25;
        }
        elsif ($key eq 'data_budget_mb') {
            $value = $value =~ /^\d+$/ ? int($value) : 100;
            $value = 1 if $value < 1;
        }
        elsif ($key eq 'artist_refresh_days' || $key eq 'empty_artist_refresh_days') {
            $value = defined($value) && $value =~ /^\d+$/ && $value > 0 && $value <= 4294967295 ? int($value) : 0;
        }
        elsif ($controls{$key} && ($controls{$key}{type} || '') eq 'enum') {
            my %allowed = map { $_ => 1 } @{$controls{$key}{values} || []};
            $value = $controls{$key}{factory_default} unless defined($value) && $allowed{$value};
        }
        elsif ($controls{$key} && ($controls{$key}{type} || '') eq 'boolean') {
            $value = $value ? 1 : 0;
        }
        elsif ($controls{$key} && ($controls{$key}{type} || '') eq 'integer') {
            $value = _clamp($key, $value);
        }
        $params->{$param} = $value;
        $prefs->set($key, $value);
    }
    if ($changed) {
        my $revision = $prefs->get('settings_revision') || 1;
        $prefs->set('settings_revision', $revision + 1);
    }
    return $class->SUPER::handler($client, $params);
}

sub _format_bytes {
    my ($bytes) = @_;
    $bytes = 0 unless defined $bytes && $bytes =~ /^\d+(?:\.\d+)?$/;
    return sprintf('%.1f MB', $bytes / 1_000_000) if $bytes >= 1_000_000;
    return sprintf('%.1f kB', $bytes / 1_000) if $bytes >= 1_000;
    return sprintf('%d B', $bytes);
}

sub _budget_full {
    my ($bytes, $limit_mb) = @_;
    return 0 unless defined($bytes) && $bytes =~ /^\d+$/ && defined($limit_mb) && $limit_mb =~ /^\d+$/ && $limit_mb > 0;
    return $bytes >= $limit_mb * 1_000_000 ? 1 : 0;
}

sub _clamp {
    my ($key, $value) = @_;
    my $descriptor = Plugins::ListenBrainzGuidance::Provider::guidance_provider_descriptor_v1();
    my ($control) = grep { $_->{key} eq $key } @{$descriptor->{controls}};
    $value = $control->{factory_default} unless defined $value && $value =~ /^-?\d+$/;
    $value = int($value);
    $value = $control->{minimum} if $value < $control->{minimum};
    $value = $control->{maximum} if $value > $control->{maximum};
    return $value;
}

1;
