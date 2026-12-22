// the plugin's entry point (The Workshop builds TheDynamoProcessor in without this file)
#include "PluginProcessor.h"

juce::AudioProcessor* JUCE_CALLTYPE createPluginFilter() { return new TheDynamoProcessor(); }
