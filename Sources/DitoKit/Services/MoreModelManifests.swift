// More of the exact files Dito accepts. See ModelManifest.

extension ModelManifest {
    static let parakeetUnified = ModelManifest(
        repository: "FluidInference/parakeet-unified-en-0.6b-coreml",
        revision: "d32e972dd4315f1dc3f6be28fb2aab0ab3e80358",
        files: [
            "parakeet_unified_decoder.mlmodelc/analytics/coremldata.bin": "9ae70f6559989f88b856b326e59315798f9f0d08207a19fcc2dd3287a30088a5",
            "parakeet_unified_decoder.mlmodelc/coremldata.bin": "ce99c4488840fc463d59f8d4d6d2a9e8ceae8138ead51e3c265dde4d2ba4a0e9",
            "parakeet_unified_decoder.mlmodelc/model.mil": "6e60965b89c93943aa2be2d991c2461108145851fde05e1d048223a32d4cb20d",
            "parakeet_unified_decoder.mlmodelc/weights/weight.bin": "96f990461a5986d5e7309ad1a0f36084fbf0f4b28aec35948f8b8d0dcbf8599e",
            "parakeet_unified_encoder_int8.mlmodelc/analytics/coremldata.bin": "57e116a9d5765e39c0cdf754137ab744ddae34d9c6d68a5fdcad6600ae3a7b6b",
            "parakeet_unified_encoder_int8.mlmodelc/coremldata.bin": "54f533d30343d5e62b324a0691e4c262a6768b07b6e88e7aa14c617a2baba8a3",
            "parakeet_unified_encoder_int8.mlmodelc/model.mil": "c1c5d71c6cbf4d35bba08458746bde3640da7b1b444e1229a269393a58222c10",
            "parakeet_unified_encoder_int8.mlmodelc/weights/weight.bin": "f984b81590a4deae041ae20fbab8981c2d2a5b528b2ac81fae81c432633535c6",
            "parakeet_unified_joint_decision_single_step.mlmodelc/analytics/coremldata.bin": "163877ad14af97ec4107cd854fd1c6d336ee5d40ad25a657cc764fb763f452f5",
            "parakeet_unified_joint_decision_single_step.mlmodelc/coremldata.bin": "68a081570a48b52ec9379e153bd56748a5408a50be16767601563f231eaeff03",
            "parakeet_unified_joint_decision_single_step.mlmodelc/model.mil": "03c21096090bcd0b71c896c5ae0eb815db31a91c6676f572a7868eee4299abe3",
            "parakeet_unified_joint_decision_single_step.mlmodelc/weights/weight.bin": "06831afa6d1beb0c0b10350ebf7886bc37638e951d14e738d7e06fbd2a05012f",
            "vocab.json": "e1a7bff4f5df133c0f4ad47b8e43c96f6bf1865d99126a4c4725ef51d0108bec",
        ])

    static let barkClean = ModelManifest(
        repository: "FluidInference/bark-3.0-coreml",
        revision: "73b0c0da665d29ea0332e9f0d32da8e26a4cdb38",
        files: [
            "Decoder.mlmodelc/analytics/coremldata.bin": "d00e8baa4b1d7fc164d7cbbb96ed294d531ba6fb684a1aa79f66d4e4fbdbd5da",
            "Decoder.mlmodelc/coremldata.bin": "b33a57a008e7b138574bac1219037aadd7054caebfc42d0fa4adc97050f6a836",
            "Decoder.mlmodelc/metadata.json": "de3e22da7619f1ba9ae8ab3676ece49a999b93b3ca2a6653687c54b0e69419fc",
            "Decoder.mlmodelc/model.mil": "34bd2cc0a00dd7a485f0aa90f58d6b516c94ee8f4842de92aad7b581849df289",
            "Decoder.mlmodelc/weights/weight.bin": "6220cd08cb7eaacf5106da134c40f57e13783342c09f1be250dd31cc1b8b8a94",
            "Encoder.mlmodelc/analytics/coremldata.bin": "8f6763508e0d6caad8152bcc72cf8be1647f568c3cdc5c5ff9732c1c69e2734c",
            "Encoder.mlmodelc/coremldata.bin": "e08f511d23e5642bc45f6ecc0bc930e00f8f105d6a6c33fe03f83c8da9253070",
            "Encoder.mlmodelc/model.mil": "0442825ac24b17cd861db7a8bda7cda16c3372c8228331e640196965f190583d",
            "Encoder.mlmodelc/weights/weight.bin": "4216107d2214bd058aec94c2e0f9a7e8114f5274cf0c6a28ffb8f21ea56337eb",
            "JointDecisionv3.mlmodelc/analytics/coremldata.bin": "a55f011ca119fc7913ffc905ef48079572c4f54b6e5ed34a033f69c5422be0b6",
            "JointDecisionv3.mlmodelc/coremldata.bin": "2f5d97969689b6397b8f2e8ba31a1d4684a41ec373ecf56d4ee751efb2ca5073",
            "JointDecisionv3.mlmodelc/metadata.json": "989223d0134de212bb206b7311b9f7038d26f86d0d43a88b17deee895d0a931e",
            "JointDecisionv3.mlmodelc/model.mil": "167357ff6d558349e745047c6e3f610010d047ec21ab6f56df2dbb041f096baa",
            "JointDecisionv3.mlmodelc/weights/weight.bin": "4575e6ec06917259358cf17307fe7aa38d364b736e4b6c9b6e3d49169c760eee",
            "Preprocessor.mlmodelc/analytics/coremldata.bin": "c9beeb989c8d66f8be11df59bc6df277ec76cee404f6865b46243835ef562f6d",
            "Preprocessor.mlmodelc/coremldata.bin": "dbde3f2300842c1fd51ef3ff948a0bcffe65ffd2dca10707f2509f32c1d65b1d",
            "Preprocessor.mlmodelc/metadata.json": "2a98699e22d279dd37fa1d238aeb1c6db1df0d6fad687775324157689d8f3acf",
            "Preprocessor.mlmodelc/model.mil": "4b8518a956450fec57f06c2a21bdffc26973f7f1fa6842fb38fe917f896b6b93",
            "Preprocessor.mlmodelc/weights/weight.bin": "129b76e3aeafa8afa3ea76d995b964b145fe83700d579f6ff42c4c38fa0968ea",
            "parakeet_vocab.json": "7ec60e05f1b24480736ec0eed40900f4626bce1fa9a60fd700ec7e2a59198735",
        ])

    static let phonon2 = ModelManifest(
        repository: "FluidInference/phonon-2-coreml",
        revision: "1702fc22e76f203d5ca464cd5d3ef130a45ce2c0",
        files: [
            "Decoder.mlmodelc/analytics/coremldata.bin": "3d1a9cd4d7b7956d20c48d9a8041717f9f02c6db72dfeda565080e1cff1db3a3",
            "Decoder.mlmodelc/coremldata.bin": "2590e4588972f8d3d1ddb10ce603decffd2e9bb79a88c6096a58c5732f6369fd",
            "Decoder.mlmodelc/model.mil": "956f600207f88396017ca5c96cfa3acd5bfee60835a5b44b762e033a8fb28955",
            "Decoder.mlmodelc/weights/weight.bin": "05181616ed1af70b2aad0463d08d1d73a245af4ccb6159df79994f28c135d9d6",
            "Encoder.mlmodelc/analytics/coremldata.bin": "3d674b78b1a6916586611089d7ac80b4d20d94f691c0497f92b2a58339c5a0e2",
            "Encoder.mlmodelc/coremldata.bin": "4b661445d3e93201e3d70d616eaa9f061117a4ee1e4a6191d18a23dc23068b84",
            "Encoder.mlmodelc/model.mil": "b8954fb3ef2fedcb9ce01c67f0490cfd905b79862a33912dea12100cd24a5170",
            "Encoder.mlmodelc/weights/weight.bin": "d6a51593fc07b3c81989d5f871f687e78c52998aae0b06d000faced47313edb0",
            "JointDecisionv3.mlmodelc/analytics/coremldata.bin": "7b53f663c4400205f8bc00243076de50f95d8a1a64978dee7232eb0ddc7d683c",
            "JointDecisionv3.mlmodelc/coremldata.bin": "8d2170f28b28466476f62484a0c8b07c2d31713ac254d1b7cf80eba8070e9554",
            "JointDecisionv3.mlmodelc/model.mil": "791b3c3cf3eb2079c84623fc880f6bba008d1366e5f8b03e9a8ed8bd4d7194a0",
            "JointDecisionv3.mlmodelc/weights/weight.bin": "5f922e335bc57174645fd6ede581395f1ae846f7227898301b5a1a7585f4ab45",
            "Preprocessor.mlmodelc/analytics/coremldata.bin": "c9beeb989c8d66f8be11df59bc6df277ec76cee404f6865b46243835ef562f6d",
            "Preprocessor.mlmodelc/coremldata.bin": "dbde3f2300842c1fd51ef3ff948a0bcffe65ffd2dca10707f2509f32c1d65b1d",
            "Preprocessor.mlmodelc/metadata.json": "2a98699e22d279dd37fa1d238aeb1c6db1df0d6fad687775324157689d8f3acf",
            "Preprocessor.mlmodelc/model.mil": "4b8518a956450fec57f06c2a21bdffc26973f7f1fa6842fb38fe917f896b6b93",
            "Preprocessor.mlmodelc/weights/weight.bin": "129b76e3aeafa8afa3ea76d995b964b145fe83700d579f6ff42c4c38fa0968ea",
            "parakeet_vocab.json": "7ec60e05f1b24480736ec0eed40900f4626bce1fa9a60fd700ec7e2a59198735",
        ])

    static let phonon25 = ModelManifest(
        repository: "ferdinandl007/phonon-2.5-ane-coreml",
        revision: "a3de99843d5a0c69ea83ba83aa2ff60f28783da8",
        files: [
            "Decoder.mlmodelc/analytics/coremldata.bin": "5b2525c711f8783b795b9f27224a49145c434ce09b95a344ef5b6aecc15ea08e",
            "Decoder.mlmodelc/coremldata.bin": "a9a6b4564de276924dd979a0428a898d9ff7333866e59210043fffb436c0b354",
            "Decoder.mlmodelc/model.mil": "94e9364518669746d02ddc9eee45d33438f603bf2730da5e9a9fc7ca353f8d6b",
            "Decoder.mlmodelc/weights/weight.bin": "05181616ed1af70b2aad0463d08d1d73a245af4ccb6159df79994f28c135d9d6",
            "Encoder.mlmodelc/analytics/coremldata.bin": "5812eb31d490f9d410534f980670ae801fba4d6e5ecacc8b37e6379871f7c851",
            "Encoder.mlmodelc/coremldata.bin": "a7ddf1f4460ad25300a5e195af40c1c96f8aa6ef4ccd55bd9075c9bf72fbd428",
            "Encoder.mlmodelc/model.mil": "4e8a1662c6c088072109f834468fef140074ed9093f192d393266aac4f4c9184",
            "Encoder.mlmodelc/weights/weight.bin": "6c9789b02f98ae93203b780725c71d82dc67199e50eaedbc2ce15f9bd8a92dbe",
            "JointDecisionv3.mlmodelc/analytics/coremldata.bin": "3458cd1aa9d45e6585a226bfc551ac546b4c92b95af9931134ba034a74ea8665",
            "JointDecisionv3.mlmodelc/coremldata.bin": "5cdf3d930943ad5eb2021bd2382a73eaa1626e9cc64d54474e7711afca5d9679",
            "JointDecisionv3.mlmodelc/model.mil": "e57be293aab524b7f4a4ab7bc572d3a69b04dcb44b277429f699a76425c8a1eb",
            "JointDecisionv3.mlmodelc/weights/weight.bin": "5f922e335bc57174645fd6ede581395f1ae846f7227898301b5a1a7585f4ab45",
            "Preprocessor.mlmodelc/analytics/coremldata.bin": "c9beeb989c8d66f8be11df59bc6df277ec76cee404f6865b46243835ef562f6d",
            "Preprocessor.mlmodelc/coremldata.bin": "dbde3f2300842c1fd51ef3ff948a0bcffe65ffd2dca10707f2509f32c1d65b1d",
            "Preprocessor.mlmodelc/metadata.json": "2a98699e22d279dd37fa1d238aeb1c6db1df0d6fad687775324157689d8f3acf",
            "Preprocessor.mlmodelc/model.mil": "4b8518a956450fec57f06c2a21bdffc26973f7f1fa6842fb38fe917f896b6b93",
            "Preprocessor.mlmodelc/weights/weight.bin": "129b76e3aeafa8afa3ea76d995b964b145fe83700d579f6ff42c4c38fa0968ea",
            "parakeet_vocab.json": "3c278905d679b4b3e6b7be337edb8f9c0fce73a3708d5fe7a4a3bc7a12e719e1",
        ])

    static let cohereNano = ModelManifest(
        repository: "FluidInference/cohere-transcribe-2.0-nano-coreml",
        revision: "e7abe35295a4d6e7cea3d8c81655f7223f10b31f",
        files: [
            "cohere_cross_kv.mlmodelc/analytics/coremldata.bin": "d0a57fa09e967b8dc6cf4c7eee3f18573851e5fad59f88ec8d9342c87e544393",
            "cohere_cross_kv.mlmodelc/coremldata.bin": "31d91870cebca71a254aaac74d610a9bfb5255a69e35314b0c4acaf1979fdf56",
            "cohere_cross_kv.mlmodelc/metadata.json": "1a6b24a3e0a9061e104950c7cb67f4aba648f8318973b8477b7ed9abc6392bff",
            "cohere_cross_kv.mlmodelc/model.mil": "3da561cffc85ae35d080fd3183a937de2d68f98b15a1b5904d47cc5bb928ed9f",
            "cohere_cross_kv.mlmodelc/weights/weight.bin": "9bb78b81803bcbf2e4d194dfebf2e84a96359fc56d94404bab3a80b661d328d7",
            "cohere_decoder_cache_external_v5_int8.mlmodelc/analytics/coremldata.bin": "d2db31cba9f1bce69328b494634b0e600c0d3edd6839821d4a143357711fafd3",
            "cohere_decoder_cache_external_v5_int8.mlmodelc/coremldata.bin": "a9135d4ea66cc3b0458b91426fd82e574e973ce25ffeb974c14db90043fe8725",
            "cohere_decoder_cache_external_v5_int8.mlmodelc/metadata.json": "2b476dae224f26b5ce2b997e81d6426283435165667e347132ac453c19870395",
            "cohere_decoder_cache_external_v5_int8.mlmodelc/model.mil": "96d840cbd1117078d602cf2b6015b641f9369322c4acd78f0f2d3f693aed0f86",
            "cohere_decoder_cache_external_v5_int8.mlmodelc/weights/weight.bin": "1151b9245a6a68e1fd2479805e6032943ba20e9903d53ec54442602010cf728b",
            "cohere_encoder_v3.mlmodelc/analytics/coremldata.bin": "c467108ec9242bedfdc18019cd433fd7af1aeaeee579b1ca7282f7cb78cc0287",
            "cohere_encoder_v3.mlmodelc/coremldata.bin": "a8a91233101c67e7cf5b20651960075b78cb84ddfefe5ddcbf2ff364c1505192",
            "cohere_encoder_v3.mlmodelc/metadata.json": "35483b73da322692e7900ed793e8aa8430a89da6bc436f021fee4d32a2e4a5ab",
            "cohere_encoder_v3.mlmodelc/model.mil": "f3e39a468d1056b3aaab655dc1d4a56fc51052c50f5ca75c647e4e72e7b1461a",
            "cohere_encoder_v3.mlmodelc/weights/weight.bin": "6c7432dab450c7ada136c3b7efaceaac68cbddfba32c0cf664b07e79c8229475",
            "vocab.json": "43439bf10b6818ed8df748a119abd0c8bd8d4d783baf5fa470d3a16903311076",
        ])
}
