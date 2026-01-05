import ArgumentParser

@main
struct Music: ParsableCommand {
    static var configuration = CommandConfiguration(
        commandName: "music",
        abstract: "Control Apple Music from the command line",
        version: "1.0.0",
        subcommands: [
            SearchCommand.self,
            CatalogCommand.self,
            NowPlayingCommand.self,
            DetailsCommand.self,
            PlayCommand.self,
            PauseCommand.self,
            NextCommand.self,
            PrevCommand.self,
            SeekCommand.self,
            VolumeCommand.self,
        ],
        defaultSubcommand: NowPlayingCommand.self
    )
}
