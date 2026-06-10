#!/usr/bin/env nextflow

nextflow.enable.dsl = 2

/*
 * Direct nf-core subworkflow replay for:
 * NFCORE_DEMULTIPLEX:DEMULTIPLEX:BCL_DEMULTIPLEX
 *
 * This wrapper imports the original nf-core/demultiplex modules from the
 * checked-out 1.7.1 source revision and feeds them data from the successful
 * Seqera Platform workflow root 2JxQcPv0w4sLZ8.
 */

include { UNTAR as UNTAR_FLOWCELL } from '../../../../repos/nf-core-demultiplex-1.7.1/modules/nf-core/untar/main'
include { BCL_DEMULTIPLEX        } from '../../../../repos/nf-core-demultiplex-1.7.1/subworkflows/nf-core/bcl_demultiplex/main'

workflow {
    def lane = params.flowcell_lane == null ? null : params.flowcell_lane as Integer
    def meta = [id: params.flowcell_id.toString(), lane: lane]

    ch_archive = Channel.of([meta, file(params.flowcell_tar, checkIfExists: true)])
    ch_samplesheet = Channel.of([meta, file(params.samplesheet, checkIfExists: true)])

    UNTAR_FLOWCELL(ch_archive)

    ch_flowcell = ch_samplesheet
        .join(UNTAR_FLOWCELL.out.untar, failOnMismatch: true, failOnDuplicate: true)
        .map { flowcell_meta, samplesheet, run_dir ->
            [flowcell_meta, samplesheet, run_dir]
        }

    BCL_DEMULTIPLEX(ch_flowcell, params.demultiplexer)

    BCL_DEMULTIPLEX.out.fastq.view { meta_out, fastq ->
        "DIRECT_NFCORE_REPLAY_FASTQ\t${meta_out.id}\t${fastq}"
    }
    BCL_DEMULTIPLEX.out.reports.view { meta_out, reports ->
        "DIRECT_NFCORE_REPLAY_REPORTS\t${meta_out.id}\t${reports}"
    }
    BCL_DEMULTIPLEX.out.sav_report.view { meta_out, report ->
        "DIRECT_NFCORE_REPLAY_SAV_REPORT\t${meta_out.id}\t${report}"
    }
}
